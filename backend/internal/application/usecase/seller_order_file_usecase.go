package usecase

import (
	"bytes"
	"context"
	"encoding/csv"
	"fmt"
	"strconv"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type sellerFileOrders interface {
	FindBySellerAndID(ctx context.Context, sellerID, orderID model.ID) (*model.Order, error)
	FindBySellerBetween(ctx context.Context, sellerID model.ID, from, to time.Time, limit int) ([]model.Order, error)
}

// SellerOrderFileUsecase makes the files a shop works with outside the app:
// its orders as CSV and the packing slip of one parcel.
type SellerOrderFileUsecase struct {
	orders sellerFileOrders
	slips  domain.PackingSlipRenderer
	now    func() time.Time
}

func NewSellerOrderFileUsecase(orders sellerFileOrders, slips domain.PackingSlipRenderer) *SellerOrderFileUsecase {
	return &SellerOrderFileUsecase{orders: orders, slips: slips, now: time.Now}
}

var orderExportTitles = []string{
	"order_id", "ordered_at", "paid_at", "status", "payment_status",
	"recipient", "phone", "address",
	"product", "variant", "sku", "quantity", "unit_price",
	"order_items", "order_discount", "order_shipping", "order_total", "order_refunded",
	"parcel", "customer_note", "bundle_discount",
}

// Export writes the orders placed in an inclusive range of Bangkok days, one
// line per product. What belongs to the whole order is only on its first
// line, so that a column adds up. The byte order mark makes Excel read Thai
// text correctly.
func (u *SellerOrderFileUsecase) Export(
	ctx context.Context, sellerID model.ID, from, to string,
) (*model.ReceiptDocument, error) {
	days, err := ParseSalesRange(from, to, u.now())
	if err != nil {
		return nil, err
	}
	window := days.Window()
	orders, err := u.orders.FindBySellerBetween(ctx, sellerID, window.From, window.To, model.MaxOrderExport+1)
	if err != nil {
		return nil, err
	}
	if len(orders) > model.MaxOrderExport {
		return nil, domain.ErrOrderExportTooLarge
	}
	var file bytes.Buffer
	file.WriteString("\ufeff")
	writer := csv.NewWriter(&file)
	_ = writer.Write(orderExportTitles)
	for i := range orders {
		writeOrderLines(writer, &orders[i])
	}
	writer.Flush()
	if err := writer.Error(); err != nil {
		return nil, err
	}
	return &model.ReceiptDocument{
		Filename: fmt.Sprintf("orders-%s-to-%s.csv",
			days.First.Format(model.SalesReportDateLayout), days.Last.Format(model.SalesReportDateLayout)),
		ContentType: "text/csv; charset=utf-8",
		Content:     file.Bytes(),
	}, nil
}

func writeOrderLines(writer *csv.Writer, order *model.Order) {
	recipient, phone, address := order.CustomerName, "", order.DeliveryAddress
	if to := order.ShippingAddress; to != nil {
		recipient, phone, address = to.RecipientName, to.Phone, to.Formatted()
	}
	amounts := []string{
		csvBaht(order.SubtotalSatang), csvBaht(order.DiscountSatang), csvBaht(order.ShippingCostSatang),
		csvBaht(order.TotalSatang), csvBaht(refundedSatang(order)),
	}
	note := plainCell(order.CustomerNote)
	for i, item := range order.Items {
		if i == 1 {
			amounts, note = make([]string, len(amounts)), ""
		}
		line := []string{
			order.ID.Hex(), csvTime(&order.CreatedAt), csvTime(order.PaidAt), order.Status, order.PaymentStatus,
			plainCell(recipient), csvPhone(phone), plainCell(address),
			plainCell(item.Name), plainCell(item.VariantName), plainCell(item.VariantSKU),
			strconv.Itoa(item.Quantity), csvBaht(item.PriceSatang),
		}
		line = append(line, amounts...)
		// Carrier and number share a cell: a spreadsheet would round a long
		// number on its own.
		parcel := strings.TrimSpace(order.TrackingCarrier + " " + order.TrackingNumber)
		_ = writer.Write(append(line, plainCell(parcel), note, csvBaht(item.BundleDiscountSatang)))
	}
}

func refundedSatang(order *model.Order) int64 {
	if order.PaymentStatus == model.PaymentStatusRefunded {
		return order.TotalSatang
	}
	return order.RefundedSatang
}

func csvBaht(satang int64) string {
	return fmt.Sprintf("%d.%02d", satang/100, satang%100)
}

func csvTime(at *time.Time) string {
	if at == nil {
		return ""
	}
	return at.In(bangkokTime).Format("2006-01-02 15:04")
}

// csvPhone writes a Thai number with dashes, or a spreadsheet would read it
// as an amount and drop its leading zero.
func csvPhone(phone string) string {
	if len(phone) >= 9 && len(phone) <= 10 && phone[0] == '0' && strings.Trim(phone, "0123456789") == "" {
		area := len(phone) - 7
		return phone[:area] + "-" + phone[area:area+3] + "-" + phone[area+3:]
	}
	return plainCell(phone)
}

// PackingSlip renders the sheet for the parcel of one of the shop's orders.
// Another shop's order is not found.
func (u *SellerOrderFileUsecase) PackingSlip(
	ctx context.Context, sellerID, orderID model.ID, language string,
) (*model.ReceiptDocument, error) {
	order, err := u.orders.FindBySellerAndID(ctx, sellerID, orderID)
	if err != nil {
		return nil, err
	}
	if order == nil {
		return nil, domain.ErrNotFound
	}
	if !order.HasPackingSlip() {
		return nil, domain.ErrPackingSlipUnavailable
	}
	content, err := u.slips.RenderPackingSlip(model.PackingSlip{Order: *order, Language: language})
	if err != nil {
		return nil, fmt.Errorf("render packing slip: %w", err)
	}
	return &model.ReceiptDocument{
		Filename:    "packing-slip-" + order.ID.Hex() + ".pdf",
		ContentType: "application/pdf",
		Content:     content,
	}, nil
}

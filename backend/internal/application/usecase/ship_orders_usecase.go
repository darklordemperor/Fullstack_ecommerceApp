package usecase

import (
	"bytes"
	"context"
	"encoding/csv"
	"errors"
	"fmt"
	"regexp"
	"strings"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// shipOrders reads what a shop has to ship.
type shipOrders interface {
	// FindForShipping lists the shop's orders with these ids; without ids,
	// the paid ones that wait for their parcel, oldest first.
	FindForShipping(ctx context.Context, sellerID model.ID, ids []model.ID, limit int) ([]model.Order, error)
}

type orderFulfillment interface {
	UpdateFulfillment(ctx context.Context, sellerID, orderID model.ID, req model.FulfillmentRequest) error
}

// ShipOrdersUsecase ships many orders at once, from a file or a list. Each
// order takes the steps it would take alone, so that customers, ledger and
// parcel tracking see no difference.
type ShipOrdersUsecase struct {
	orders      shipOrders
	fulfillment orderFulfillment
}

func NewShipOrdersUsecase(orders shipOrders, fulfillment orderFulfillment) *ShipOrdersUsecase {
	return &ShipOrdersUsecase{orders: orders, fulfillment: fulfillment}
}

var (
	shipTitles  = []string{"order_id", "recipient", "products", "carrier", "tracking_number"}
	shipHeaders = map[string]string{
		"order_id": "order_id", "carrier": "carrier", "tracking_number": "tracking_number",
		"หมายเลขคำสั่งซื้อ": "order_id", "ขนส่ง": "carrier", "เลขพัสดุ": "tracking_number",
	}
	roundedNumber = regexp.MustCompile(`^\d+([.,]\d+)?[eE]\+\d+$`)
)

// Waiting lists the orders that wait for a parcel, oldest first. It leaves the
// address out: the packing slip carries that.
func (u *ShipOrdersUsecase) Waiting(ctx context.Context, sellerID model.ID) ([]model.OrderToShip, error) {
	orders, err := u.orders.FindForShipping(ctx, sellerID, nil, model.ShipOrdersMax)
	if err != nil {
		return nil, err
	}
	waiting := make([]model.OrderToShip, 0, len(orders))
	for i := range orders {
		products := make([]string, 0, len(orders[i].Items))
		for _, item := range orders[i].Items {
			products = append(products, fmt.Sprintf("%d x %s", item.Quantity, strings.TrimSpace(item.Name+" "+item.VariantName)))
		}
		waiting = append(waiting, model.OrderToShip{
			OrderID: orders[i].ID, Recipient: recipientOf(&orders[i]),
			Products: strings.Join(products, ", "), OrderedAt: orders[i].CreatedAt,
		})
	}
	return waiting, nil
}

// File is the list of waiting orders as CSV, with empty cells for carrier and
// number.
func (u *ShipOrdersUsecase) File(ctx context.Context, sellerID model.ID) (*model.ReceiptDocument, error) {
	orders, err := u.Waiting(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	var file bytes.Buffer
	file.WriteString("\ufeff")
	writer := csv.NewWriter(&file)
	_ = writer.Write(shipTitles)
	for _, order := range orders {
		_ = writer.Write([]string{order.OrderID.Hex(), plainCell(order.Recipient), plainCell(order.Products), "", ""})
	}
	writer.Flush()
	if err := writer.Error(); err != nil {
		return nil, err
	}
	return &model.ReceiptDocument{
		Filename: "orders-to-ship.csv", ContentType: "text/csv; charset=utf-8", Content: file.Bytes(),
	}, nil
}

func recipientOf(order *model.Order) string {
	if to := order.ShippingAddress; to != nil {
		return to.RecipientName
	}
	return order.CustomerName
}

type shipRow struct {
	row    int
	id     model.ID
	parcel model.ShipParcel
}

// Ship checks every parcel and, unless it is a dry run, ships the orders
// without a refused cell. A list sent twice ships nothing twice: the orders no
// longer wait.
func (u *ShipOrdersUsecase) Ship(
	ctx context.Context,
	sellerID model.ID,
	req model.ShipOrdersRequest,
) (*model.ShipOrdersResult, error) {
	result := &model.ShipOrdersResult{
		DryRun: req.DryRun, Orders: []model.ShipOrderRow{}, Errors: []model.ProductImportError{},
	}
	rows, err := readShipParcels(req, result)
	if err != nil || len(rows) == 0 {
		return result, err
	}
	ids := make([]model.ID, len(rows))
	for i, row := range rows {
		ids[i] = row.id
	}
	found, err := u.orders.FindForShipping(ctx, sellerID, ids, len(ids))
	if err != nil {
		return nil, err
	}
	orders := make(map[model.ID]*model.Order, len(found))
	for i := range found {
		orders[found[i].ID] = &found[i]
	}
	for _, row := range rows {
		order := orders[row.id]
		code := ""
		switch {
		case order == nil:
			code = model.ShipCodeUnknownOrder
		case !waitsForParcel(order):
			code = model.ShipCodeNotWaiting
		case !req.DryRun:
			err := u.ship(ctx, sellerID, order, row.parcel)
			if errors.Is(err, ErrInvalidOrderTransition) {
				code = model.ShipCodeNotWaiting
			} else if err != nil {
				return nil, fmt.Errorf("ship order %s: %w", order.ID.Hex(), err)
			}
		}
		if code != "" {
			result.Errors = append(result.Errors, importError(row.row, "order_id", code, row.parcel.OrderID))
			continue
		}
		result.Orders = append(result.Orders, model.ShipOrderRow{
			Row: row.row, OrderID: order.ID, Recipient: recipientOf(order),
			Carrier: row.parcel.Carrier, TrackingNumber: row.parcel.TrackingNumber,
		})
	}
	if !req.DryRun {
		result.Shipped = len(result.Orders)
	}
	return result, nil
}

func waitsForParcel(order *model.Order) bool {
	return order.PaymentStatus == model.PaymentStatusPaid &&
		(order.Status == model.OrderStatusPaid || order.Status == model.OrderStatusProcessing)
}

func (u *ShipOrdersUsecase) ship(ctx context.Context, sellerID model.ID, order *model.Order, parcel model.ShipParcel) error {
	if order.Status == model.OrderStatusPaid {
		if err := u.fulfillment.UpdateFulfillment(ctx, sellerID, order.ID,
			model.FulfillmentRequest{Status: model.OrderStatusProcessing}); err != nil {
			return err
		}
	}
	return u.fulfillment.UpdateFulfillment(ctx, sellerID, order.ID, model.FulfillmentRequest{
		Status: model.OrderStatusShipped, TrackingCarrier: parcel.Carrier, TrackingNumber: parcel.TrackingNumber,
	})
}

// readShipParcels reads the file or the list and refuses single cells. In a
// file, orders without carrier and number are not to be shipped yet.
func readShipParcels(req model.ShipOrdersRequest, result *model.ShipOrdersResult) ([]shipRow, error) {
	rows := []shipRow{}
	seen := map[model.ID]bool{}
	read := func(line int, cell func(string) string) {
		parcel := model.ShipParcel{
			OrderID: cell("order_id"), Carrier: cell("carrier"), TrackingNumber: cell("tracking_number"),
		}
		before := len(result.Errors)
		refuse := func(column, code string) {
			result.Errors = append(result.Errors, importError(line, column, code, cell(column)))
		}
		id, err := model.IDFromHex(parcel.OrderID)
		if err != nil {
			refuse("order_id", model.ShipCodeUnknownOrder)
		} else if seen[id] {
			refuse("order_id", model.ImportCodeDuplicateInFile)
		}
		seen[id] = true
		for _, column := range []string{"carrier", "tracking_number"} {
			switch value := cell(column); {
			case value == "":
				refuse(column, model.ImportCodeRequired)
			case utf8.RuneCountInString(value) > model.ShipParcelMaxChars:
				refuse(column, model.ImportCodeTooLong)
			case column == "tracking_number" && roundedNumber.MatchString(value):
				refuse(column, model.ShipCodeRounded)
			}
		}
		if len(result.Errors) == before {
			rows = append(rows, shipRow{row: line, id: id, parcel: parcel})
		}
	}
	if req.CSV == "" {
		if len(req.Orders) == 0 {
			return nil, domain.ErrImportEmpty
		}
		if len(req.Orders) > model.ShipOrdersMax {
			return nil, domain.ErrShipTooManyOrders
		}
		for i, parcel := range req.Orders {
			cells := map[string]string{
				"order_id": parcel.OrderID, "carrier": parcel.Carrier, "tracking_number": parcel.TrackingNumber,
			}
			read(i+1, func(column string) string { return strings.TrimSpace(cells[column]) })
		}
		result.Rows = len(req.Orders)
		return rows, nil
	}
	_, err := readCSVRows(req.CSV, shipHeaders, 3, model.ShipOrdersMax, func(line int, cell func(string) string) {
		if cell("carrier") == "" && cell("tracking_number") == "" {
			return
		}
		result.Rows++
		read(line, cell)
	})
	switch {
	case errors.Is(err, domain.ErrImportColumns):
		return nil, domain.ErrShipColumns
	case errors.Is(err, domain.ErrImportTooManyRows):
		return nil, domain.ErrShipTooManyOrders
	case err != nil:
		return nil, err
	}
	return rows, nil
}

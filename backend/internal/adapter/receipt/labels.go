package receipt

import (
	"fmt"
	"strconv"
	"strings"
	"time"

	"ecommerce/backend/internal/domain/model"
)

// labels holds the receipt's fixed text in one language.
type labels struct {
	title, notTaxInvoice                                string
	soldBy, deliverTo                                   string
	orderNo, ordered, paid, payment, reference          string
	status, refunded                                    string
	item, qty, unitPrice, amount, sku                   string
	flashSale, quantityDiscount, bundleDiscount, points string
	subtotal, shopDiscount, platformDiscount            string
	coupons, shipping, free, total, refundedNote        string
	thanks, issued, page                                string
	packingSlip, parcel, units, packed, note            string
	months                                              [12]string
	yearOffset                                          int
}

var english = labels{
	title: "Receipt", notTaxInvoice: "Not a tax invoice",
	soldBy: "Sold by", deliverTo: "Deliver to",
	orderNo: "Order no.", ordered: "Ordered", paid: "Paid", payment: "Payment", reference: "Reference",
	status: "Status", refunded: "Refunded",
	item: "Item", qty: "Qty", unitPrice: "Unit price", amount: "Amount", sku: "SKU",
	flashSale: "Flash sale, regular price %s", quantityDiscount: "Quantity discount %d%%, regular price %s",
	bundleDiscount: "Bundle discount %s", points: "Loyalty points",
	subtotal: "Subtotal", shopDiscount: "Shop discount", platformDiscount: "Platform discount",
	coupons: "Coupons", shipping: "Shipping", free: "Free", total: "Total paid",
	refundedNote: "This order was refunded on %s.",
	thanks:       "Thank you for shopping with %s.",
	issued:       "Issued %s. Amounts are in Thai baht (THB).",
	page:         "Page %d of %d",
	packingSlip:  "Packing slip", parcel: "Parcel", units: "Items in this parcel: %d", packed: "Packed", note: "Note from the customer",
	months: [12]string{"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"},
}

var thai = labels{
	title: "ใบเสร็จรับเงิน", notTaxInvoice: "ไม่ใช่ใบกำกับภาษี",
	soldBy: "ร้านค้า", deliverTo: "จัดส่งถึง",
	orderNo: "เลขที่คำสั่งซื้อ", ordered: "วันที่สั่งซื้อ", paid: "วันที่ชำระเงิน", payment: "ช่องทางชำระเงิน",
	reference: "เลขอ้างอิง", status: "สถานะ", refunded: "คืนเงินแล้ว",
	item: "สินค้า", qty: "จำนวน", unitPrice: "ราคาต่อหน่วย", amount: "จำนวนเงิน", sku: "รหัสสินค้า",
	flashSale: "แฟลชเซล ราคาปกติ %s", quantityDiscount: "ส่วนลดซื้อหลายชิ้น %d%% ราคาปกติ %s",
	bundleDiscount: "ส่วนลดซื้อเป็นเซ็ต %s", points: "คะแนนสะสม",
	subtotal: "ยอดรวมสินค้า", shopDiscount: "ส่วนลดร้านค้า", platformDiscount: "ส่วนลดแพลตฟอร์ม",
	coupons: "คูปอง", shipping: "ค่าจัดส่ง", free: "ฟรี", total: "ยอดชำระทั้งหมด",
	refundedNote: "คำสั่งซื้อนี้คืนเงินแล้วเมื่อ %s",
	thanks:       "ขอบคุณที่ช้อปกับ %s",
	issued:       "ออกเมื่อ %s จำนวนเงินเป็นสกุลเงินบาท (THB)",
	page:         "หน้า %d จาก %d",
	packingSlip:  "ใบจัดสินค้า", parcel: "พัสดุ", units: "สินค้าในพัสดุนี้ %d ชิ้น", packed: "จัดแล้ว", note: "ข้อความจากลูกค้า",
	months: [12]string{
		"ม.ค.", "ก.พ.", "มี.ค.", "เม.ย.", "พ.ค.", "มิ.ย.",
		"ก.ค.", "ส.ค.", "ก.ย.", "ต.ค.", "พ.ย.", "ธ.ค.",
	},
	// Thai documents count years in the Buddhist era.
	yearOffset: 543,
}

func labelsFor(language string) labels {
	if language == model.ReceiptLanguageThai {
		return thai
	}
	return english
}

// bangkok is Thailand's time zone (UTC+7, no daylight saving). A fixed zone
// avoids depending on the host's time zone database.
var bangkok = time.FixedZone("ICT", 7*60*60)

func (l labels) dateTime(t time.Time) string {
	local := t.In(bangkok)
	return fmt.Sprintf("%d %s %d, %02d:%02d",
		local.Day(), l.months[local.Month()-1], local.Year()+l.yearOffset, local.Hour(), local.Minute())
}

// baht formats satang as ฿1,234.50.
func baht(satang int64) string {
	sign := ""
	if satang < 0 {
		sign, satang = "-", -satang
	}
	whole := strconv.FormatInt(satang/100, 10)
	var grouped strings.Builder
	for i, digit := range whole {
		if i > 0 && (len(whole)-i)%3 == 0 {
			grouped.WriteByte(',')
		}
		grouped.WriteRune(digit)
	}
	return fmt.Sprintf("%s฿%s.%02d", sign, grouped.String(), satang%100)
}

// providerName shows the payment provider as customers know it.
func providerName(provider string) string {
	switch provider {
	case "stripe":
		return "Stripe"
	case "mock":
		return "Mock (development)"
	case "":
		return "-"
	default:
		return provider
	}
}

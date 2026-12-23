package usecase

import (
	"fmt"
	"strings"

	"ecommerce/backend/internal/domain/model"
)

type orderEmailWords struct {
	subject, opening         map[string]string
	order, shop, total       string
	refunded, parcel, footer string
}

var orderEmailTexts = map[string]orderEmailWords{
	model.LanguageEnglish: {
		subject: map[string]string{
			model.OrderEmailPaid:      "Your payment is confirmed",
			model.OrderEmailShipped:   "Your order is on its way",
			model.OrderEmailDelivered: "Your order was delivered",
			model.OrderEmailRefunded:  "Your refund is complete",
		},
		opening: map[string]string{
			model.OrderEmailPaid:      "Thank you. We received your payment and told the shop.",
			model.OrderEmailShipped:   "The shop has sent your parcel.",
			model.OrderEmailDelivered: "Your parcel was delivered. You can review the products in the app.",
			model.OrderEmailRefunded:  "The money is on its way back to how you paid. Your bank may need a few days to show it.",
		},
		order: "Order", shop: "Shop", total: "Total", refunded: "Refunded", parcel: "Parcel",
		footer: "Open the app to see your order. You can turn these emails off there, under Notifications.",
	},
	model.LanguageThai: {
		subject: map[string]string{
			model.OrderEmailPaid:      "ยืนยันการชำระเงินแล้ว",
			model.OrderEmailShipped:   "คำสั่งซื้อของคุณกำลังจัดส่ง",
			model.OrderEmailDelivered: "จัดส่งคำสั่งซื้อของคุณแล้ว",
			model.OrderEmailRefunded:  "คืนเงินเรียบร้อยแล้ว",
		},
		opening: map[string]string{
			model.OrderEmailPaid:      "ขอบคุณที่สั่งซื้อ เราได้รับเงินของคุณและแจ้งร้านค้าแล้ว",
			model.OrderEmailShipped:   "ร้านค้าส่งพัสดุของคุณแล้ว",
			model.OrderEmailDelivered: "พัสดุของคุณส่งถึงแล้ว คุณรีวิวสินค้าได้ในแอป",
			model.OrderEmailRefunded:  "เงินกำลังคืนกลับไปยังช่องทางที่คุณชำระ ธนาคารอาจใช้เวลา 2-3 วันจึงจะแสดงยอด",
		},
		order: "คำสั่งซื้อ", shop: "ร้านค้า", total: "ยอดรวม", refunded: "ยอดคืนเงิน", parcel: "พัสดุ",
		footer: "เปิดแอปเพื่อดูคำสั่งซื้อ คุณปิดอีเมลเหล่านี้ได้ในแอปที่หน้าการแจ้งเตือน",
	},
}

// orderEmailMessage writes the email in the language the orders were placed
// in, or in both when it is not known. It never carries the address.
func orderEmailMessage(to string, email model.OrderEmail) model.EmailMessage {
	languages := []string{model.LanguageEnglish, model.LanguageThai}
	if _, known := orderEmailTexts[email.Orders[0].Language]; known {
		languages = []string{email.Orders[0].Language}
	}
	var subjects, texts []string
	for _, language := range languages {
		words := orderEmailTexts[language]
		subjects = append(subjects, words.subject[email.Event])
		texts = append(texts, words.write(email))
	}
	return model.EmailMessage{
		To: to, Subject: strings.Join(subjects, " / "), Text: strings.Join(texts, "\n\n----------\n\n"),
	}
}

func (w orderEmailWords) write(email model.OrderEmail) string {
	var text strings.Builder
	text.WriteString(w.opening[email.Event] + "\n")
	var total int64
	for i := range email.Orders {
		order := &email.Orders[i]
		total += order.TotalSatang
		fmt.Fprintf(&text, "\n%s: %s\n%s: %s\n", w.order, order.ID.Hex(), w.shop, order.SellerName)
		for _, item := range order.Items {
			name := item.Name
			if item.VariantName != "" {
				name += " (" + item.VariantName + ")"
			}
			fmt.Fprintf(&text, "- %d x %s\n", item.Quantity, name)
		}
		if email.Event == model.OrderEmailShipped && order.TrackingNumber != "" {
			fmt.Fprintf(&text, "%s: %s %s\n", w.parcel, order.TrackingCarrier, order.TrackingNumber)
		}
	}
	switch email.Event {
	case model.OrderEmailPaid:
		fmt.Fprintf(&text, "\n%s: %s\n", w.total, bahtText(total))
	case model.OrderEmailRefunded:
		// A partial refund leaves its amount on the order.
		if partial := email.Orders[0].RefundedSatang; partial > 0 {
			total = partial
		}
		fmt.Fprintf(&text, "\n%s: %s\n", w.refunded, bahtText(total))
	}
	text.WriteString("\n" + w.footer)
	return text.String()
}

// bahtText writes 129050 satang as ฿1,290.50.
func bahtText(satang int64) string {
	whole := fmt.Sprint(satang / 100)
	for i := len(whole) - 3; i > 0; i -= 3 {
		whole = whole[:i] + "," + whole[i:]
	}
	return fmt.Sprintf("฿%s.%02d", whole, satang%100)
}

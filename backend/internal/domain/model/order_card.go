package model

import "time"

// OrderCard is what a customer's order list shows of an order. The names are
// those of Order, so a client reads both the same way; the address, coupons
// and parcel steps stay with the order itself.
type OrderCard struct {
	ID              ID              `json:"id"`
	SellerID        ID              `json:"seller_id"`
	SellerName      string          `json:"seller_name"`
	Items           []OrderCardItem `json:"items"`
	TotalSatang     int64           `json:"total_satang"`
	RefundedSatang  int64           `json:"refunded_satang,omitempty"`
	Status          string          `json:"status"`
	PaymentStatus   string          `json:"payment_status"`
	ShippingMethod  string          `json:"shipping_method"`
	TrackingCarrier string          `json:"tracking_carrier,omitempty"`
	TrackingNumber  string          `json:"tracking_number,omitempty"`
	CreatedAt       time.Time       `json:"created_at"`
	CancelReason    string          `json:"cancel_reason,omitempty"`
	// Who gets it, for the lists of shops and admins only.
	CustomerName string `json:"customer_name,omitempty"`
	// Where it goes and what the customer wrote, for the shop only.
	CustomerNote    string         `json:"customer_note,omitempty"`
	DeliveryAddress string         `json:"delivery_address,omitempty"`
	ShipBy          string         `json:"ship_by,omitempty"`
	Recipient       *CardRecipient `json:"shipping_address,omitempty"`
}

// CardRecipient is the part of a ShippingAddress that a shop's list shows.
type CardRecipient struct {
	RecipientName string `json:"recipient_name"`
	Phone         string `json:"phone,omitempty"`
}

type OrderCardItem struct {
	ProductID   ID     `json:"product_id"`
	VariantID   string `json:"variant_id,omitempty"`
	VariantName string `json:"variant_name,omitempty"`
	Name        string `json:"name"`
	PriceSatang int64  `json:"price_satang"`
	Image       string `json:"image"`
	Quantity    int    `json:"quantity"`
}

// OrderCards are the cards of orders; never nil, so that JSON has a list.
func OrderCards(orders []Order) []OrderCard {
	cards := make([]OrderCard, len(orders))
	for i, order := range orders {
		items := make([]OrderCardItem, len(order.Items))
		for j, item := range order.Items {
			items[j] = OrderCardItem{
				ProductID: item.ProductID, VariantID: item.VariantID, VariantName: item.VariantName, Name: item.Name,
				PriceSatang: item.PriceSatang, Image: item.Image, Quantity: item.Quantity,
			}
		}
		cards[i] = OrderCard{
			ID: order.ID, SellerID: order.SellerID, SellerName: order.SellerName, Items: items,
			TotalSatang: order.TotalSatang, RefundedSatang: order.RefundedSatang,
			Status: order.Status, PaymentStatus: order.PaymentStatus, ShippingMethod: order.ShippingMethod,
			TrackingCarrier: order.TrackingCarrier, TrackingNumber: order.TrackingNumber, CreatedAt: order.CreatedAt,
			CancelReason: order.CancelReason,
		}
	}
	return cards
}

// AdminOrderCards are the cards of orders with their customers' names.
func AdminOrderCards(orders []Order) []OrderCard {
	cards := OrderCards(orders)
	for i, order := range orders {
		cards[i].CustomerName = order.CustomerName
	}
	return cards
}

// ShopOrderCards are the cards of a shop's own orders: they also say whom to
// send the parcel to.
func ShopOrderCards(orders []Order) []OrderCard {
	cards := AdminOrderCards(orders)
	for i, order := range orders {
		cards[i].CustomerNote = order.CustomerNote
		cards[i].DeliveryAddress = order.DeliveryAddress
		cards[i].ShipBy = order.ShipBy
		if address := order.ShippingAddress; address != nil {
			cards[i].Recipient = &CardRecipient{RecipientName: address.RecipientName, Phone: address.Phone}
		}
	}
	return cards
}

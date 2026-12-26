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
}

type OrderCardItem struct {
	ProductID   ID     `json:"product_id"`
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
				ProductID: item.ProductID, VariantName: item.VariantName, Name: item.Name,
				PriceSatang: item.PriceSatang, Image: item.Image, Quantity: item.Quantity,
			}
		}
		cards[i] = OrderCard{
			ID: order.ID, SellerID: order.SellerID, SellerName: order.SellerName, Items: items,
			TotalSatang: order.TotalSatang, RefundedSatang: order.RefundedSatang,
			Status: order.Status, PaymentStatus: order.PaymentStatus, ShippingMethod: order.ShippingMethod,
			TrackingCarrier: order.TrackingCarrier, TrackingNumber: order.TrackingNumber, CreatedAt: order.CreatedAt,
		}
	}
	return cards
}

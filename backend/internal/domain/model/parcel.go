package model

import "time"

// Steps of a parcel as its carrier reports them.
const (
	ParcelPickedUp       = "picked_up"
	ParcelInTransit      = "in_transit"
	ParcelOutForDelivery = "out_for_delivery"
	ParcelDelivered      = "delivered"
)

// ParcelEvent is one step of a parcel on its way to the customer.
type ParcelEvent struct {
	Status string    `json:"status"`
	At     time.Time `json:"at"`
}

// Parcel is what a carrier needs to find a parcel.
type Parcel struct {
	Carrier   string
	Number    string
	ShippedAt time.Time
}

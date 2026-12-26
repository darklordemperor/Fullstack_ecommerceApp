package usecase

import (
	"errors"
	"fmt"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestReadShipParcels(t *testing.T) {
	first, second := model.NewID().Hex(), model.NewID().Hex()
	file := strings.Join([]string{
		"order_id,recipient,products,carrier,tracking_number",
		first + ",Somchai,1 x Mug,Kerry, TH001 ",
		second + ",Malee,1 x Mug,,",
		first + ",Somchai,1 x Mug,Kerry,TH002",
		"nonsense,,,Kerry,TH003",
		second + ",Malee,1 x Mug,Kerry,",
		model.NewID().Hex() + ",,,Kerry,1.23457E+15",
		model.NewID().Hex() + ",,," + strings.Repeat("ก", 101) + ",TH004",
	}, "\n")
	result := &model.ShipOrdersResult{}
	rows, err := readShipParcels(model.ShipOrdersRequest{CSV: file}, result)
	if err != nil {
		t.Fatal(err)
	}
	if len(rows) != 1 || rows[0].row != 2 || rows[0].parcel.TrackingNumber != "TH001" {
		t.Fatalf("rows = %+v", rows)
	}
	if result.Rows != 6 {
		t.Fatalf("counted %d rows, want 6: the line without a parcel is left out", result.Rows)
	}
	var got []string
	for _, refused := range result.Errors {
		got = append(got, fmt.Sprint(refused.Row, " ", refused.Column, " ", refused.Code))
	}
	want := "4 order_id duplicate_in_file|5 order_id unknown_order|6 tracking_number required|" +
		"7 tracking_number rounded_number|8 carrier too_long"
	if strings.Join(got, "|") != want {
		t.Fatalf("errors = %v", got)
	}
}

func TestReadShipParcelsRefusesWholeLists(t *testing.T) {
	for name, test := range map[string]struct {
		req  model.ShipOrdersRequest
		want error
	}{
		"nothing":  {model.ShipOrdersRequest{}, domain.ErrImportEmpty},
		"columns":  {model.ShipOrdersRequest{CSV: "order_id,carrier\n1,2"}, domain.ErrShipColumns},
		"too many": {model.ShipOrdersRequest{Orders: make([]model.ShipParcel, 201)}, domain.ErrShipTooManyOrders},
	} {
		if _, err := readShipParcels(test.req, &model.ShipOrdersResult{}); !errors.Is(err, test.want) {
			t.Errorf("%s: error = %v, want %v", name, err, test.want)
		}
	}
}

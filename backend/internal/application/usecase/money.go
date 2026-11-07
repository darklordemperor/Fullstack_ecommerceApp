package usecase

import (
	"errors"
	"math"

	"ecommerce/backend/internal/domain/model"
)

var ErrInvalidMoney = errors.New("money must have at most two decimal places")

func bahtToSatang(value float64) (int64, error) {
	if math.IsNaN(value) || math.IsInf(value, 0) ||
		value > float64(math.MaxInt64)/100 ||
		value < float64(math.MinInt64)/100 {
		return 0, ErrInvalidMoney
	}
	scaled := value * 100
	rounded := math.Round(scaled)
	if math.Abs(scaled-rounded) > 0.000001 {
		return 0, ErrInvalidMoney
	}
	return int64(rounded), nil
}

func satangToBaht(value int64) float64 {
	return float64(value) / 100
}

func productPriceSatang(product *model.Product) (int64, error) {
	if product.PriceSatang > 0 {
		return product.PriceSatang, nil
	}
	return bahtToSatang(product.Price)
}

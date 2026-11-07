package usecase

import (
	"context"
	"errors"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestProductGetHidesBannedOrUnapprovedSeller(t *testing.T) {
	t.Parallel()
	productID := model.NewID()
	sellerID := model.NewID()
	product := &model.Product{
		ID: productID, SellerID: sellerID, Name: "Hidden product",
	}
	repository := &checkoutProductRepo{
		products: map[model.ID]*model.Product{productID: product},
	}
	userRepository := &sellerUserFake{users: map[model.ID]*model.User{
		sellerID: {
			ID: sellerID, SellerStatus: "approved", Banned: true,
		},
	}}
	products := NewProductUsecase(repository, userRepository)

	if _, err := products.Get(context.Background(), productID); !errors.Is(
		err,
		domain.ErrNotFound,
	) {
		t.Fatalf("expected banned seller product to be hidden, got %v", err)
	}

	userRepository.users[sellerID].Banned = false
	userRepository.users[sellerID].SellerStatus = "pending"
	if _, err := products.Get(context.Background(), productID); !errors.Is(
		err,
		domain.ErrNotFound,
	) {
		t.Fatalf("expected unapproved seller product to be hidden, got %v", err)
	}

	userRepository.users[sellerID].SellerStatus = "approved"
	loaded, err := products.Get(context.Background(), productID)
	if err != nil || loaded != product {
		t.Fatalf("expected approved seller product, product=%+v error=%v", loaded, err)
	}
}

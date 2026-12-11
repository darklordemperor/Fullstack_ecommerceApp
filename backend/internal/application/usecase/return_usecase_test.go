package usecase

import (
	"context"
	"errors"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// adminReturnsFake records the filter the admin list asks the store for.
type adminReturnsFake struct {
	domain.ReturnRepository
	filters []string
}

func (f *adminReturnsFake) PageForAdmin(
	_ context.Context,
	filter string,
	page model.PageRequest,
) ([]model.ReturnRequest, model.PageMeta, error) {
	f.filters = append(f.filters, filter)
	return []model.ReturnRequest{{Status: model.ReturnStatusRequested}}, model.PageMeta{Page: page.Page, Limit: page.Limit, Total: 1}, nil
}

func TestAdminReturnsFilter(t *testing.T) {
	store := &adminReturnsFake{}
	returns := NewReturnUsecase(store, nil, nil, nil, nil, nil)
	page := model.PageRequest{Page: 1, Limit: 20}

	for _, filter := range []string{"", model.ReturnFilterOpen, model.ReturnFilterClosed, model.ReturnFilterAll} {
		listed, err := returns.AdminReturns(context.Background(), filter, page)
		if err != nil || len(listed.Items) != 1 || listed.Meta.Total != 1 {
			t.Fatalf("filter %q: %+v, %v", filter, listed, err)
		}
	}
	want := []string{model.ReturnFilterOpen, model.ReturnFilterOpen, model.ReturnFilterClosed, model.ReturnFilterAll}
	for i, filter := range want {
		if store.filters[i] != filter {
			t.Fatalf("store filters = %v, want %v (no filter means open)", store.filters, want)
		}
	}

	if _, err := returns.AdminReturns(context.Background(), model.ReturnStatusRequested, page); !errors.Is(err, domain.ErrInvalidAdminQuery) {
		t.Fatalf("a status name is not a filter: %v", err)
	}
	if len(store.filters) != len(want) {
		t.Fatalf("an invalid filter reached the store: %v", store.filters)
	}
}

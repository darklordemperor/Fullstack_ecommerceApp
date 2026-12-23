package usecase

import (
	"context"
	"errors"
	"sync"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestProductTurnsAreTakenOneAtATime(t *testing.T) {
	turns := newProductTurns()
	lamp, desk := model.NewID(), model.NewID()
	// Opposite orders and a repeated line: neither may block forever.
	carts := [][]model.ID{{lamp, desk}, {desk, lamp, desk}, {lamp}}
	ctx, cancel := context.WithTimeout(t.Context(), 10*time.Second)
	defer cancel()
	inside := map[model.ID]int{} // unguarded: the race detector checks the turns too
	var group sync.WaitGroup
	for i := range 60 {
		group.Go(func() {
			cart := carts[i%len(carts)]
			giveBack, err := turns.take(ctx, cart)
			if err != nil {
				t.Errorf("take: %v", err)
				return
			}
			defer giveBack()
			if len(cart) == 1 {
				inside[lamp]++
				if inside[lamp] != 1 {
					t.Error("two checkouts of one product at once")
				}
				inside[lamp]--
			}
		})
	}
	group.Wait()
	if len(turns.turns) != 0 {
		t.Fatalf("%d products are still remembered", len(turns.turns))
	}
}

func TestWaitingForAProductTurnEndsWithTheRequest(t *testing.T) {
	turns := newProductTurns()
	lamp, desk := model.ID("a"), model.ID("b")
	giveBack, err := turns.take(t.Context(), []model.ID{desk})
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 20*time.Millisecond)
	defer cancel()
	if _, err := turns.take(ctx, []model.ID{lamp, desk}); !errors.Is(err, context.DeadlineExceeded) {
		t.Fatalf("waiting ended with %v", err)
	}
	// The product it already had is free again.
	other, err := turns.take(t.Context(), []model.ID{lamp})
	if err != nil {
		t.Fatal(err)
	}
	other()
	giveBack()
	if len(turns.turns) != 0 {
		t.Fatalf("%d products are still remembered", len(turns.turns))
	}
}

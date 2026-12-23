package usecase

import (
	"context"
	"slices"
	"sync"

	"ecommerce/backend/internal/domain/model"
)

// productTurns lets checkouts of the same product go one after the other
// inside this process. Two transactions that change one product at the same
// moment cannot both succeed: MongoDB undoes one, which then starts over
// after a growing pause, so during a rush the unlucky customers wait longest.
//
// It only saves that work. The transaction still decides about stock, also
// against other API instances.
type productTurns struct {
	mu    sync.Mutex
	turns map[model.ID]*productTurn
}

type productTurn struct {
	taken chan struct{}
	// users holds or waits for the turn; at zero it is forgotten.
	users int
}

func newProductTurns() *productTurns {
	return &productTurns{turns: map[model.ID]*productTurn{}}
}

// take waits for the turn of every product and returns what gives them back
// (once, however often it is called), or ctx's error. The order is fixed, so two carts with the same products
// cannot wait for each other.
func (p *productTurns) take(ctx context.Context, products []model.ID) (func(), error) {
	products = slices.Clone(products)
	slices.Sort(products)
	products = slices.Compact(products)
	held := make([]model.ID, 0, len(products))
	giveBack := sync.OnceFunc(func() {
		for _, id := range held {
			p.leave(id, true)
		}
	})
	for _, id := range products {
		select {
		case p.join(id).taken <- struct{}{}:
			held = append(held, id)
		case <-ctx.Done():
			p.leave(id, false)
			giveBack()
			return nil, ctx.Err()
		}
	}
	return giveBack, nil
}

func (p *productTurns) join(id model.ID) *productTurn {
	p.mu.Lock()
	defer p.mu.Unlock()
	turn := p.turns[id]
	if turn == nil {
		turn = &productTurn{taken: make(chan struct{}, 1)}
		p.turns[id] = turn
	}
	turn.users++
	return turn
}

func (p *productTurns) leave(id model.ID, held bool) {
	p.mu.Lock()
	defer p.mu.Unlock()
	turn := p.turns[id]
	if held {
		<-turn.taken
	}
	turn.users--
	if turn.users == 0 {
		delete(p.turns, id)
	}
}

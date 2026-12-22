package usecase

import "context"

type workObserverFake struct{ polls, items, failed int }

func (f *workObserverFake) Polled(string) { f.polls++ }

func (f *workObserverFake) Started(ctx context.Context, _ string) (context.Context, func(error)) {
	return ctx, func(err error) {
		f.items++
		if err != nil {
			f.failed++
		}
	}
}

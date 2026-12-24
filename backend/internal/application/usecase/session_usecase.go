package usecase

import (
	"context"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// SessionUsecase shows a user where they are signed in and signs devices out.
type SessionUsecase struct {
	sessions domain.SessionRepository
	tx       domain.TransactionManager
	// refreshTTL is how long an ended session is remembered: a renewal that
	// ran while it ended can have left a token that lives that long.
	refreshTTL time.Duration
	now        func() time.Time
}

func NewSessionUsecase(
	sessions domain.SessionRepository, tx domain.TransactionManager, refreshTTL time.Duration,
) *SessionUsecase {
	return &SessionUsecase{sessions: sessions, tx: tx, refreshTTL: refreshTTL, now: func() time.Time { return time.Now().UTC() }}
}

// List returns the user's sessions, the calling one first.
func (u *SessionUsecase) List(ctx context.Context, userID, current model.ID) ([]model.Session, error) {
	sessions, err := u.sessions.Active(ctx, userID, u.now())
	if err != nil {
		return nil, err
	}
	for i := range sessions {
		sessions[i].Current = sessions[i].ID == current
	}
	slices.SortStableFunc(sessions, func(a, b model.Session) int {
		switch {
		case a.Current == b.Current:
			return 0
		case a.Current:
			return -1
		default:
			return 1
		}
	})
	return sessions, nil
}

// End signs one session out. Another user's session, or one that is over, is
// not found.
func (u *SessionUsecase) End(ctx context.Context, userID, sessionID model.ID) error {
	return u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
		now := u.now()
		sessions, err := u.sessions.Active(ctx, userID, now)
		if err != nil {
			return err
		}
		if !slices.ContainsFunc(sessions, func(s model.Session) bool { return s.ID == sessionID }) {
			return domain.ErrNotFound
		}
		return u.sessions.End(ctx, userID, []model.ID{sessionID}, now, now.Add(-u.refreshTTL))
	})
}

// EndOthers signs out every session but the current one and returns how many.
func (u *SessionUsecase) EndOthers(ctx context.Context, userID, current model.ID) (int, error) {
	ended := 0
	err := u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
		ended = 0
		// The list is bounded, so an account with more takes several rounds.
		for {
			now := u.now()
			sessions, err := u.sessions.Active(ctx, userID, now)
			if err != nil {
				return err
			}
			others := make([]model.ID, 0, len(sessions))
			for _, session := range sessions {
				if session.ID != current {
					others = append(others, session.ID)
				}
			}
			if len(others) == 0 {
				return u.sessions.ForgetPushDevices(ctx, userID, current)
			}
			if err := u.sessions.End(ctx, userID, others, now, now.Add(-u.refreshTTL)); err != nil {
				return err
			}
			ended += len(others)
		}
	})
	return ended, err
}

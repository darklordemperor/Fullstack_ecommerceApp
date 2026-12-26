package usecase

import (
	"context"
	"fmt"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

// WithEmailChange lets signed-in users move their account to another address.
func (u *AccountUsecase) WithEmailChange(
	emails domain.EmailChangeRepository,
	notifications domain.NotificationRepository,
	tx domain.TransactionManager,
) *AccountUsecase {
	u.emails, u.notifications, u.tx = emails, notifications, tx
	return u
}

// RequestEmailChange mails a code to the new address after checking the
// password. The account keeps its address until the code comes back.
func (u *AccountUsecase) RequestEmailChange(ctx context.Context, userID model.ID, req model.ChangeEmailRequest) error {
	user, err := u.load(ctx, userID)
	if err != nil {
		return err
	}
	if bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(req.Password)) != nil {
		return domain.ErrCurrentPasswordIncorrect
	}
	email := strings.ToLower(strings.TrimSpace(req.NewEmail))
	if email == user.Email {
		return domain.ErrEmailUnchanged
	}
	// Registration says the same about an address that is taken.
	taken, err := u.users.FindByEmail(ctx, email)
	if err != nil {
		return err
	}
	if taken != nil {
		return domain.ErrEmailAlreadyExists
	}
	return u.issueTo(ctx, user, model.AccountCodeEmailChange, email)
}

// ConfirmEmailChange moves the account to the address the code was mailed to,
// which is confirmed by that. Other codes, mailed to the old address, stop
// working, and the old address is told. Sessions stay: the password is the
// same.
func (u *AccountUsecase) ConfirmEmailChange(ctx context.Context, userID model.ID, code string) (*model.User, error) {
	user, err := u.load(ctx, userID)
	if err != nil {
		return nil, err
	}
	redeemed, err := u.redeem(ctx, user, model.AccountCodeEmailChange, code)
	if err != nil {
		return nil, err
	}
	err = u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
		if err := u.emails.ChangeEmail(ctx, user.ID, user.Email, redeemed.Email, u.now()); err != nil {
			return err
		}
		for _, purpose := range []string{model.AccountCodePasswordReset, model.AccountCodeEmailVerification} {
			pending, err := u.codes.Find(ctx, user.ID, purpose)
			if err != nil {
				return fmt.Errorf("read pending codes: %w", err)
			}
			if pending == nil {
				continue
			}
			if _, err := u.codes.Consume(ctx, pending.ID); err != nil {
				return fmt.Errorf("drop pending codes: %w", err)
			}
		}
		masked := model.MaskEmail(redeemed.Email)
		notice := model.AppNotification{
			UserID: user.ID, Type: model.NotificationTypeEmailChanged,
			Title:     "Your email address was changed",
			Body:      "You sign in with " + masked + " now. If this was not you, change your password and contact support.",
			Data:      map[string]string{"email": masked},
			DedupeKey: "email_changed:" + model.NewID().Hex(),
		}
		if user.EmailVerified {
			notice.EmailTo = user.Email
		}
		return u.notifications.CreateMany(ctx, []model.AppNotification{notice})
	})
	if err != nil {
		return nil, err
	}
	return u.load(ctx, userID)
}

// emailChangeCodeEmail goes to the new address, which may be somebody else's
// by mistake: it names no account.
func emailChangeCodeEmail(to, code string) model.EmailMessage {
	minutes := int(accountCodeTTL / time.Minute)
	return model.EmailMessage{
		To:      to,
		Subject: "Confirm your new email / ยืนยันอีเมลใหม่ของคุณ",
		Text: fmt.Sprintf(
			"Your code to use this address for your account is %s. It expires in %d minutes.\n"+
				"If you did not ask for this, ignore this email.\n\n"+
				"รหัสสำหรับใช้อีเมลนี้กับบัญชีของคุณคือ %s ใช้ได้ภายใน %d นาที\n"+
				"หากคุณไม่ได้ขอเปลี่ยนอีเมล ไม่ต้องดำเนินการใดๆ",
			code, minutes, code, minutes,
		),
	}
}

// emailChangedMessage warns the old address, in both languages and without a
// link, like the notice of a new sign-in.
func emailChangedMessage(notification *model.AppNotification) model.EmailMessage {
	email := notification.Data["email"]
	at := notification.CreatedAt.In(time.FixedZone("Bangkok", 7*60*60)).Format("2006-01-02 15:04")
	return model.EmailMessage{
		To:      notification.EmailTo,
		Subject: "Your account's email address was changed / อีเมลของบัญชีคุณถูกเปลี่ยน",
		Text: fmt.Sprintf(`Your account no longer uses this address.

New address: %s
Time: %s (Bangkok)

If this was you, there is nothing to do.
If not, open the app where you are still signed in, change your password, and contact support under Account > Customer Support.

----------

บัญชีของคุณไม่ได้ใช้อีเมลนี้แล้ว

อีเมลใหม่: %s
เวลา: %s (เวลาไทย)

หากเป็นคุณ ไม่ต้องทำอะไร
หากไม่ใช่ ให้เปิดแอปในเครื่องที่ยังเข้าสู่ระบบอยู่ เปลี่ยนรหัสผ่าน และติดต่อฝ่ายช่วยเหลือที่ บัญชี > ความช่วยเหลือ
`, email, at, email, at),
	}
}

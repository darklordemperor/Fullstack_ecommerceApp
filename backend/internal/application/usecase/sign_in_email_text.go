package usecase

import (
	"fmt"
	"time"

	"ecommerce/backend/internal/domain/model"
)

// signInEmailMessage is in both languages: the device that signed in may not
// be the user's, so its language says nothing about theirs. It has no link,
// so a copy of it with one stands out.
func signInEmailMessage(to string, notification *model.AppNotification) model.EmailMessage {
	device := notification.Data["device"]
	english, thai := device, device
	if device == "" {
		english, thai = "an unknown device", "อุปกรณ์ที่ไม่รู้จัก"
	}
	at := notification.CreatedAt.In(time.FixedZone("Bangkok", 7*60*60)).Format("2006-01-02 15:04")
	return model.EmailMessage{
		To:      to,
		Subject: "New sign-in to your account / มีการเข้าสู่ระบบใหม่ในบัญชีของคุณ",
		Text: fmt.Sprintf(`Your account was signed in on a device it did not know.

Device: %s
Time: %s (Bangkok)

If this was you, there is nothing to do.
If not, open the app, change your password, and sign that device out under Profile > Signed-in devices.

----------

บัญชีของคุณถูกเข้าสู่ระบบจากอุปกรณ์ที่ไม่เคยใช้มาก่อน

อุปกรณ์: %s
เวลา: %s (เวลาไทย)

หากเป็นคุณ ไม่ต้องทำอะไร
หากไม่ใช่ ให้เปิดแอป เปลี่ยนรหัสผ่าน และนำอุปกรณ์นั้นออกจากระบบที่ โปรไฟล์ > อุปกรณ์ที่เข้าสู่ระบบ
`, english, at, thai, at),
	}
}

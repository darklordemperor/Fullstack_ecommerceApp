package usecase

import (
	"crypto/hmac"
	"crypto/sha1" //nolint:gosec // RFC 6238's default, the only hash every authenticator app supports.
	"crypto/subtle"
	"encoding/base32"
	"encoding/binary"
	"fmt"
	"net/url"
	"time"
)

const (
	totpStepSeconds = 30
	totpIssuer      = "Marketplace Admin"
)

var totpEncoding = base32.StdEncoding.WithPadding(base32.NoPadding)

// totpCode is the 6-digit code of one time step (RFC 6238).
func totpCode(secret []byte, step int64) string {
	var counter [8]byte
	binary.BigEndian.PutUint64(counter[:], uint64(step)) //nolint:gosec // steps count from 1970 and are positive.
	mac := hmac.New(sha1.New, secret)
	mac.Write(counter[:])
	sum := mac.Sum(nil)
	offset := sum[len(sum)-1] & 0x0f
	value := binary.BigEndian.Uint32(sum[offset:offset+4]) & 0x7fffffff
	return fmt.Sprintf("%06d", value%1_000_000)
}

// matchTOTP returns the time step a code belongs to. The previous and next
// steps count too, for clocks that differ by up to half a minute.
func matchTOTP(secret []byte, code string, now time.Time) (int64, bool) {
	current := now.Unix() / totpStepSeconds
	for step := current - 1; step <= current+1; step++ {
		if subtle.ConstantTimeCompare([]byte(totpCode(secret, step)), []byte(code)) == 1 {
			return step, true
		}
	}
	return 0, false
}

func totpURI(secret []byte, email string) string {
	query := url.Values{"secret": {totpEncoding.EncodeToString(secret)}, "issuer": {totpIssuer}}
	return (&url.URL{
		Scheme: "otpauth", Host: "totp", Path: "/" + totpIssuer + ":" + email,
		RawQuery: query.Encode(),
	}).String()
}

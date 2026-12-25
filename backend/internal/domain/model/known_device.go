package model

import (
	"slices"
	"strings"
	"time"
	"unicode"
)

// NotificationTypeNewSignIn tells a user that a device their account had not
// seen before signed in; data.device names it.
const NotificationTypeNewSignIn = "new_sign_in"

// MaxKnownDevices bounds the devices remembered per account.
const MaxKnownDevices = 20

// KnownDevice is a device or browser an account signed in with. Its name is
// all that is known, so two phones of the same model count as one.
type KnownDevice struct {
	Device string `json:"device"`
	// LastSignInAt is at most a day old for a device in use: it only decides
	// which one to forget first.
	LastSignInAt time.Time `json:"last_sign_in_at"`
}

// RememberDevice adds a sign-in to the known devices, latest first. changed
// is false when nothing worth storing happened, and isNew is true when the
// account knew other devices but not this one: the very first is no news.
func RememberDevice(known []KnownDevice, device string, now time.Time) (devices []KnownDevice, isNew, changed bool) {
	index := slices.IndexFunc(known, func(k KnownDevice) bool { return k.Device == device })
	if index >= 0 && now.Sub(known[index].LastSignInAt) < 24*time.Hour {
		return known, false, false
	}
	devices = append(make([]KnownDevice, 0, len(known)+1), KnownDevice{Device: device, LastSignInAt: now})
	for i, other := range known {
		if i != index {
			devices = append(devices, other)
		}
	}
	return devices[:min(len(devices), MaxKnownDevices)], index < 0 && len(known) > 0, true
}

// PlainDeviceName keeps the letters, digits and simple marks of a device
// name. The device chose it, so a message must not carry a link in it.
func PlainDeviceName(name string) string {
	return strings.Join(strings.Fields(strings.Map(func(r rune) rune {
		if unicode.IsLetter(r) || unicode.IsMark(r) || unicode.IsDigit(r) || strings.ContainsRune(" -_,()+", r) {
			return r
		}
		return ' '
	}, name)), " ")
}

package model

import (
	"crypto/rand"
	"encoding/binary"
	"encoding/hex"
	"errors"
	"strings"
	"sync/atomic"
	"time"
)

const idByteLength = 12

var ErrInvalidID = errors.New("invalid id")

var (
	idProcessUnique [5]byte
	idCounter       atomic.Uint32
)

func init() {
	if _, err := rand.Read(idProcessUnique[:]); err != nil {
		panic("seed domain id process value: " + err.Error())
	}
	var seed [4]byte
	if _, err := rand.Read(seed[:]); err != nil {
		panic("seed domain id counter: " + err.Error())
	}
	idCounter.Store(binary.BigEndian.Uint32(seed[:]))
}

// ID is the storage-neutral identifier used by domain entities. Its 24-digit
// hexadecimal representation keeps the existing public API and MongoDB ObjectID
// values stable without coupling the domain to the MongoDB driver.
type ID string

func NewID() ID {
	var bytes [idByteLength]byte
	binary.BigEndian.PutUint32(bytes[:4], uint32(time.Now().Unix()))
	copy(bytes[4:9], idProcessUnique[:])
	counter := idCounter.Add(1)
	bytes[9] = byte(counter >> 16)
	bytes[10] = byte(counter >> 8)
	bytes[11] = byte(counter)
	return ID(hex.EncodeToString(bytes[:]))
}

func IDFromHex(value string) (ID, error) {
	if len(value) != idByteLength*2 {
		return "", ErrInvalidID
	}
	decoded, err := hex.DecodeString(value)
	if err != nil || len(decoded) != idByteLength {
		return "", ErrInvalidID
	}
	return ID(strings.ToLower(value)), nil
}

func (id ID) Hex() string {
	return string(id)
}

func (id ID) IsZero() bool {
	return id == ""
}

func (id ID) String() string {
	return string(id)
}

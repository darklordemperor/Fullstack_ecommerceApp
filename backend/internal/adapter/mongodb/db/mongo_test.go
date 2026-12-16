package db

import (
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

func TestWithClientTuningSetsPoolWireAndTimeoutOptions(t *testing.T) {
	opts := options.Client()
	WithClientTuning(ClientTuning{
		Compressors: []string{"zstd", "zlib"}, MaxConnIdle: 5 * time.Minute,
		MaxConnecting: 4, OperationTimeout: 30 * time.Second,
	})(opts)
	if len(opts.Compressors) != 2 || opts.Compressors[0] != "zstd" {
		t.Errorf("compressors: %v", opts.Compressors)
	}
	if opts.MaxConnIdleTime == nil || *opts.MaxConnIdleTime != 5*time.Minute {
		t.Errorf("idle: %v", opts.MaxConnIdleTime)
	}
	if opts.MaxConnecting == nil || *opts.MaxConnecting != 4 {
		t.Errorf("connecting: %v", opts.MaxConnecting)
	}
	if opts.Timeout == nil || *opts.Timeout != 30*time.Second {
		t.Errorf("timeout: %v", opts.Timeout)
	}

	untouched := options.Client()
	WithClientTuning(ClientTuning{})(untouched)
	if untouched.Compressors != nil || untouched.Timeout != nil || untouched.MaxConnecting != nil {
		t.Errorf("zero tuning must leave the driver defaults: %+v", untouched)
	}
}

// Package storage holds ImageStore adapters: local disk for development and
// an S3-compatible bucket (AWS S3, Cloudflare R2, MinIO) for deployments.
package storage

import (
	"context"
	"fmt"
	"os"
	"path"
	"path/filepath"
	"strings"

	"ecommerce/backend/internal/domain"
)

// LocalImageStore writes files under dir; the API serves them at /media/.
// It suits one development instance, not several replicas.
type LocalImageStore struct {
	dir     string
	baseURL string
}

var _ domain.ImageStore = (*LocalImageStore)(nil)

// NewLocalImageStore stores under dir. An empty baseURL yields /media/<key>
// paths that clients resolve against the API origin, so web, desktop and the
// Android emulator (10.0.2.2) all reach the same file.
func NewLocalImageStore(dir, baseURL string) (*LocalImageStore, error) {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return nil, fmt.Errorf("create media directory: %w", err)
	}
	if baseURL == "" {
		baseURL = "/media"
	}
	return &LocalImageStore{dir: dir, baseURL: strings.TrimRight(baseURL, "/")}, nil
}

func (s *LocalImageStore) Dir() string { return s.dir }

func (s *LocalImageStore) Put(_ context.Context, key, _ string, data []byte) error {
	target, err := s.path(key)
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(target), 0o755); err != nil {
		return fmt.Errorf("create media folder: %w", err)
	}
	// Write then rename so a reader never sees a partial file.
	temp, err := os.CreateTemp(filepath.Dir(target), ".upload-*")
	if err != nil {
		return fmt.Errorf("create media file: %w", err)
	}
	defer os.Remove(temp.Name())
	if _, err := temp.Write(data); err != nil {
		temp.Close()
		return fmt.Errorf("write media file: %w", err)
	}
	if err := temp.Close(); err != nil {
		return fmt.Errorf("close media file: %w", err)
	}
	if err := os.Rename(temp.Name(), target); err != nil {
		return fmt.Errorf("store media file: %w", err)
	}
	return nil
}

func (s *LocalImageStore) PublicURL(key string) string {
	return s.baseURL + "/" + key
}

// path maps a key to a file inside dir, refusing anything that would escape
// it.
func (s *LocalImageStore) path(key string) (string, error) {
	clean := path.Clean("/" + key)
	if key == "" || clean != "/"+key || strings.Contains(key, "\\") {
		return "", fmt.Errorf("invalid media key %q: %w", key, domain.ErrImageStorage)
	}
	return filepath.Join(s.dir, filepath.FromSlash(strings.TrimPrefix(clean, "/"))), nil
}

// Delete removes the file; a missing file is not an error.
func (s *LocalImageStore) Delete(_ context.Context, key string) error {
	target, err := s.path(key)
	if err != nil {
		return err
	}
	if err := os.Remove(target); err != nil && !os.IsNotExist(err) {
		return fmt.Errorf("delete media file: %w", err)
	}
	return nil
}

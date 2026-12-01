package storage

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"testing"

	"ecommerce/backend/internal/domain"
)

func TestLocalImageStoreWritesFilesUnderItsDirectory(t *testing.T) {
	dir := t.TempDir()
	store, err := NewLocalImageStore(dir, "")
	if err != nil {
		t.Fatalf("new store: %v", err)
	}
	if err := store.Put(context.Background(), "images/product/abc.jpg", "image/jpeg", []byte("jpeg")); err != nil {
		t.Fatalf("put: %v", err)
	}
	data, err := os.ReadFile(filepath.Join(dir, "images", "product", "abc.jpg"))
	if err != nil || string(data) != "jpeg" {
		t.Fatalf("stored file: %q %v", data, err)
	}
	if got := store.PublicURL("images/product/abc.jpg"); got != "/media/images/product/abc.jpg" {
		t.Fatalf("default public URL should be API-relative, got %q", got)
	}
	leftovers, _ := filepath.Glob(filepath.Join(dir, "images", "product", ".upload-*"))
	if len(leftovers) != 0 {
		t.Fatalf("temporary files left behind: %v", leftovers)
	}
}

func TestLocalImageStoreUsesAConfiguredBaseURL(t *testing.T) {
	store, err := NewLocalImageStore(t.TempDir(), "https://cdn.example.test/media/")
	if err != nil {
		t.Fatalf("new store: %v", err)
	}
	if got := store.PublicURL("images/a.jpg"); got != "https://cdn.example.test/media/images/a.jpg" {
		t.Fatalf("unexpected URL %q", got)
	}
}

func TestLocalImageStoreRefusesKeysOutsideItsDirectory(t *testing.T) {
	store, err := NewLocalImageStore(t.TempDir(), "")
	if err != nil {
		t.Fatalf("new store: %v", err)
	}
	for _, key := range []string{"", "../escape.jpg", "images/../../escape.jpg", "/abs.jpg", `images\..\x.jpg`, "images//x.jpg"} {
		if err := store.Put(context.Background(), key, "image/jpeg", []byte("x")); !errors.Is(err, domain.ErrImageStorage) {
			t.Fatalf("key %q should be refused, got %v", key, err)
		}
	}
}

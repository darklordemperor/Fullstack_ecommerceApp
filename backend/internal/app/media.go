package app

import (
	"context"
	"log/slog"
	"net/http"
	"os"

	"ecommerce/backend/internal/adapter/storage"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/platform/config"
	"github.com/gin-gonic/gin"
)

// newImageStore builds the configured media store. For local storage it also
// returns the directory the API serves at /media.
func newImageStore(cfg config.Config) (domain.ImageStore, string, error) {
	if cfg.MediaStorage == "s3" {
		store, err := storage.NewS3ImageStore(storage.S3Config{
			Endpoint: cfg.MediaS3Endpoint, Region: cfg.MediaS3Region,
			Bucket: cfg.MediaS3Bucket, AccessKey: cfg.MediaS3AccessKey,
			SecretKey: cfg.MediaS3SecretKey, UseSSL: cfg.MediaS3UseSSL,
			PublicBaseURL: cfg.MediaPublicBaseURL,
		})
		return store, "", err
	}
	store, err := storage.NewLocalImageStore(cfg.MediaLocalDir, cfg.MediaPublicBaseURL)
	if err != nil {
		return nil, "", err
	}
	return store, store.Dir(), nil
}

// registerLocalMedia serves stored images from disk. Keys are content
// hashes, so responses never change and may be cached for a year; directory
// listings are disabled.
func registerLocalMedia(router *gin.Engine, dir string) {
	files := http.StripPrefix("/media/", http.FileServer(filesOnly{http.Dir(dir)}))
	router.GET("/media/*filepath", func(c *gin.Context) {
		c.Header("Cache-Control", "public, max-age=31536000, immutable")
		c.Header("X-Content-Type-Options", "nosniff")
		files.ServeHTTP(c.Writer, c.Request)
	})
}

// filesOnly serves files and answers 404 for folders, so nothing lists what
// was uploaded.
type filesOnly struct{ root http.FileSystem }

func (f filesOnly) Open(name string) (http.File, error) {
	file, err := f.root.Open(name)
	if err != nil {
		return nil, err
	}
	info, err := file.Stat()
	if err != nil || info.IsDir() {
		file.Close()
		return nil, os.ErrNotExist
	}
	return file, nil
}

// mediaBackfill moves inline base64 images to storage once at startup.
func mediaBackfill(cfg config.Config, images *usecase.ImageUsecase) func(context.Context) {
	return func(ctx context.Context) {
		if !cfg.MediaBackfill {
			return
		}
		result, err := images.BackfillInlineImages(ctx, 20)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, "inline image backfill failed", "error", err,
				"images", result.Images, "documents", result.Documents)
			return
		}
		if result.Images > 0 || result.Failed > 0 {
			slog.InfoContext(ctx, "inline images moved to media storage",
				"images", result.Images, "documents", result.Documents, "failed", result.Failed)
		}
	}
}

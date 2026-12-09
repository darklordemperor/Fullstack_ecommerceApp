package storage

import (
	"bytes"
	"context"
	"fmt"
	"strings"

	"ecommerce/backend/internal/domain"
	"github.com/minio/minio-go/v7"
	"github.com/minio/minio-go/v7/pkg/credentials"
)

// S3Config describes an S3-compatible bucket. PublicBaseURL is where clients
// read objects: a CDN or the bucket's public endpoint. Making the bucket (or
// the CDN origin) publicly readable is deployment configuration.
type S3Config struct {
	Endpoint      string
	Region        string
	Bucket        string
	AccessKey     string
	SecretKey     string
	UseSSL        bool
	PublicBaseURL string
}

type S3ImageStore struct {
	client  *minio.Client
	bucket  string
	baseURL string
}

var _ domain.ImageStore = (*S3ImageStore)(nil)

func NewS3ImageStore(cfg S3Config) (*S3ImageStore, error) {
	client, err := minio.New(cfg.Endpoint, &minio.Options{
		Creds:  credentials.NewStaticV4(cfg.AccessKey, cfg.SecretKey, ""),
		Secure: cfg.UseSSL,
		Region: cfg.Region,
	})
	if err != nil {
		return nil, fmt.Errorf("create s3 client: %w", err)
	}
	return &S3ImageStore{
		client: client, bucket: cfg.Bucket,
		baseURL: strings.TrimRight(cfg.PublicBaseURL, "/"),
	}, nil
}

// Put stores the object as immutable: keys are content hashes, so a key's
// bytes never change and clients may cache them for a year.
func (s *S3ImageStore) Put(ctx context.Context, key, contentType string, data []byte) error {
	_, err := s.client.PutObject(ctx, s.bucket, key, bytes.NewReader(data), int64(len(data)),
		minio.PutObjectOptions{
			ContentType:  contentType,
			CacheControl: "public, max-age=31536000, immutable",
		})
	if err != nil {
		return fmt.Errorf("put s3 object %s: %w", key, err)
	}
	return nil
}

func (s *S3ImageStore) PublicURL(key string) string {
	return s.baseURL + "/" + key
}

// EnsureBucket creates the bucket when missing; used by development and the
// integration suite against MinIO.
func (s *S3ImageStore) EnsureBucket(ctx context.Context, region string) error {
	exists, err := s.client.BucketExists(ctx, s.bucket)
	if err != nil {
		return fmt.Errorf("check s3 bucket: %w", err)
	}
	if exists {
		return nil
	}
	if err := s.client.MakeBucket(ctx, s.bucket, minio.MakeBucketOptions{Region: region}); err != nil {
		return fmt.Errorf("create s3 bucket: %w", err)
	}
	return nil
}

// Get reads an object back; tests use it to verify uploads.
func (s *S3ImageStore) Get(ctx context.Context, key string) ([]byte, string, error) {
	object, err := s.client.GetObject(ctx, s.bucket, key, minio.GetObjectOptions{})
	if err != nil {
		return nil, "", err
	}
	defer object.Close()
	info, err := object.Stat()
	if err != nil {
		return nil, "", err
	}
	var buf bytes.Buffer
	if _, err := buf.ReadFrom(object); err != nil {
		return nil, "", err
	}
	return buf.Bytes(), info.ContentType, nil
}

// Delete removes the object; S3 treats a missing key as success.
func (s *S3ImageStore) Delete(ctx context.Context, key string) error {
	if err := s.client.RemoveObject(ctx, s.bucket, key, minio.RemoveObjectOptions{}); err != nil {
		return fmt.Errorf("delete s3 object %s: %w", key, err)
	}
	return nil
}

//go:build integration

package app_test

import (
	"bytes"
	"context"
	"encoding/base64"
	"encoding/json"
	"image"
	"image/color"
	"image/jpeg"
	"image/png"
	"io"
	"mime/multipart"
	"net/http"
	"os"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/adapter/imaging"
	"ecommerce/backend/internal/adapter/mongodb/repository"
	"ecommerce/backend/internal/adapter/storage"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func testPNG(t *testing.T, width, height int) []byte {
	t.Helper()
	img := image.NewRGBA(image.Rect(0, 0, width, height))
	for x := 0; x < width; x++ {
		img.Set(x, height/2, color.RGBA{R: 220, G: 40, B: 40, A: 255})
	}
	var out bytes.Buffer
	if err := png.Encode(&out, img); err != nil {
		t.Fatalf("encode png: %v", err)
	}
	return out.Bytes()
}

// upload posts data as the multipart "file" field.
func (s *integrationServer) upload(t *testing.T, path, token string, data []byte) apiResponse {
	t.Helper()
	var body bytes.Buffer
	form := multipart.NewWriter(&body)
	part, err := form.CreateFormFile("file", "photo.png")
	if err != nil {
		t.Fatalf("create form file: %v", err)
	}
	if _, err := part.Write(data); err != nil {
		t.Fatalf("write form file: %v", err)
	}
	if err := form.Close(); err != nil {
		t.Fatalf("close form: %v", err)
	}
	req, err := http.NewRequestWithContext(t.Context(), http.MethodPost, s.url+path, &body)
	if err != nil {
		t.Fatalf("build upload: %v", err)
	}
	req.Header.Set("Content-Type", form.FormDataContentType())
	req.Header.Set("Authorization", "Bearer "+token)
	response, err := s.client.Do(req)
	if err != nil {
		t.Fatalf("upload %s: %v", path, err)
	}
	defer response.Body.Close()
	payload, err := io.ReadAll(response.Body)
	if err != nil {
		t.Fatalf("read upload response: %v", err)
	}
	result := apiResponse{status: response.StatusCode, body: payload, header: response.Header}
	if err := json.Unmarshal(payload, &result.apiEnvelope); err != nil {
		t.Fatalf("decode upload response (%d): %v\n%s", response.StatusCode, err, payload)
	}
	return result
}

// fetchImage reads a stored image through its public reference.
func (s *integrationServer) fetchImage(t *testing.T, reference string) (*http.Response, image.Image) {
	t.Helper()
	url := reference
	if strings.HasPrefix(reference, "/") {
		url = s.url + reference
	}
	response, err := s.client.Get(url)
	if err != nil {
		t.Fatalf("get %s: %v", url, err)
	}
	defer response.Body.Close()
	data, _ := io.ReadAll(response.Body)
	if response.StatusCode != http.StatusOK {
		t.Fatalf("get %s: status %d", url, response.StatusCode)
	}
	img, err := jpeg.Decode(bytes.NewReader(data))
	if err != nil {
		t.Fatalf("stored image %s is not a JPEG: %v", url, err)
	}
	return response, img
}

func TestImageUploadsAreStoredServedAndReferenced(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)

	uploadResponse := server.upload(t, "/api/v1/seller/images", seller.Token, testPNG(t, 2400, 1200))
	requireSuccess(t, uploadResponse, http.StatusCreated)
	var uploaded model.UploadedImage
	decodeJSON(t, uploadResponse.Data, &uploaded)
	if !strings.HasPrefix(uploaded.URL, "/media/images/product/") ||
		uploaded.ThumbnailURL != strings.TrimSuffix(uploaded.URL, ".jpg")+"-thumb.jpg" ||
		uploaded.Width != 1600 || uploaded.Height != 800 {
		t.Fatalf("unexpected upload result: %+v", uploaded)
	}
	served, full := server.fetchImage(t, uploaded.URL)
	if served.Header.Get("Content-Type") != "image/jpeg" ||
		!strings.Contains(served.Header.Get("Cache-Control"), "immutable") ||
		served.Header.Get("X-Content-Type-Options") != "nosniff" {
		t.Fatalf("unexpected media headers: %v", served.Header)
	}
	if full.Bounds().Dx() != 1600 {
		t.Fatalf("served image should be 1600px wide, got %d", full.Bounds().Dx())
	}
	if _, thumb := server.fetchImage(t, uploaded.ThumbnailURL); thumb.Bounds().Dx() != 400 {
		t.Fatalf("thumbnail should be 400px wide, got %d", thumb.Bounds().Dx())
	}
	listing, err := server.client.Get(server.url + "/media/images/product/")
	if err != nil {
		t.Fatalf("get media folder: %v", err)
	}
	listing.Body.Close()
	if listing.StatusCode == http.StatusOK {
		t.Fatal("media folders must not be listed")
	}

	requireError(t, server.upload(t, "/api/v1/seller/images", customer.Token, testPNG(t, 10, 10)),
		http.StatusForbidden, "forbidden")
	requireError(t, server.upload(t, "/api/v1/seller/images", seller.Token, []byte("not an image")),
		http.StatusBadRequest, "validation_error")
	requireError(t, server.upload(t, "/api/v1/seller/images", seller.Token, make([]byte, model.MaxImageUploadBytes+1)),
		http.StatusRequestEntityTooLarge, "image_too_large")

	draft := validProduct("Uploaded Image Lamp", 150)
	draft["images"] = []string{uploaded.URL}
	product := createProduct(t, server, seller.Token, draft)
	if len(product.Images) != 1 || product.Images[0] != uploaded.URL {
		t.Fatalf("product should reference the upload: %+v", product.Images)
	}
	inlineDraft := validProduct("Inline Image Lamp", 150)
	inlineDraft["images"] = []string{"data:image/png;base64," + base64.StdEncoding.EncodeToString(testPNG(t, 4, 4))}
	requireError(t, server.request(t, http.MethodPost, "/api/v1/products", seller.Token, "", inlineDraft),
		http.StatusBadRequest, "inline_image_not_allowed")

	profileResponse := server.upload(t, "/api/v1/users/me/profile-image", customer.Token, testPNG(t, 300, 300))
	requireSuccess(t, profileResponse, http.StatusCreated)
	var profileImage model.UploadedImage
	decodeJSON(t, profileResponse.Data, &profileImage)
	meResponse := server.request(t, http.MethodGet, "/api/v1/users/me", customer.Token, "", nil)
	requireSuccess(t, meResponse, http.StatusOK)
	var me model.User
	decodeJSON(t, meResponse.Data, &me)
	if !strings.HasPrefix(profileImage.URL, "/media/images/profile/") || me.ProfileImage != profileImage.URL {
		t.Fatalf("profile image not applied: upload=%+v me=%q", profileImage, me.ProfileImage)
	}
}

func TestInlineImageBackfillRewritesEveryStoredCopy(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Legacy Image Lamp", 150))
	ctx := t.Context()
	inline := "data:image/png;base64," + base64.StdEncoding.EncodeToString(testPNG(t, 64, 64))
	undecodable := "data:image/png;base64,bm90IGFuIGltYWdl"
	kept := "https://example.test/product.png"

	database := server.database
	if _, err := database.Collection("products").UpdateOne(ctx, bson.M{"_id": product.ID},
		bson.M{"$set": bson.M{"images": bson.A{inline, kept, undecodable}}}); err != nil {
		t.Fatalf("seed product: %v", err)
	}
	if _, err := database.Collection("users").UpdateOne(ctx, bson.M{"email": testCustomerEmail},
		bson.M{"$set": bson.M{"profile_image": inline}}); err != nil {
		t.Fatalf("seed user: %v", err)
	}
	cartID, orderID, checkoutID := model.NewID(), model.NewID(), model.NewID()
	items := bson.A{bson.M{"name": "Lamp", "image": inline}, bson.M{"name": "Other", "image": kept}}
	mustInsert := func(collection string, doc bson.M) {
		if _, err := database.Collection(collection).InsertOne(ctx, doc); err != nil {
			t.Fatalf("seed %s: %v", collection, err)
		}
	}
	mustInsert("carts", bson.M{"_id": cartID, "user_id": model.NewID(), "items": items})
	mustInsert("orders", bson.M{"_id": orderID, "customer_id": model.NewID(), "items": items})
	mustInsert("checkout_requests", bson.M{"_id": checkoutID, "user_id": model.NewID(), "key": "legacy-image-receipt",
		"cart": bson.M{"items": items}})

	store, err := storage.NewLocalImageStore(server.mediaDir, "")
	if err != nil {
		t.Fatalf("open media store: %v", err)
	}
	images := usecase.NewImageUsecase(imaging.NewProcessor(), store, repository.NewUserRepository(database)).
		WithLegacyImages(repository.NewLegacyImageRepository(database))
	result, err := images.BackfillInlineImages(ctx, 5)
	if err != nil {
		t.Fatalf("backfill: %v", err)
	}
	if result.Images != 1 || result.Documents != 5 || result.Failed != 1 {
		t.Fatalf("unexpected backfill result: %+v", result)
	}

	var stored model.Product
	productResponse := server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex(), "", "", nil)
	requireSuccess(t, productResponse, http.StatusOK)
	decodeJSON(t, productResponse.Data, &stored)
	moved := stored.Images[0]
	if !strings.HasPrefix(moved, "/media/images/legacy/") || stored.Images[1] != kept || stored.Images[2] != undecodable {
		t.Fatalf("product images not rewritten as expected: %v", stored.Images)
	}
	server.fetchImage(t, moved)

	var user struct {
		ProfileImage string `bson:"profile_image"`
	}
	if err := database.Collection("users").FindOne(ctx, bson.M{"email": testCustomerEmail}).Decode(&user); err != nil || user.ProfileImage != moved {
		t.Fatalf("profile image not rewritten: %q %v", user.ProfileImage, err)
	}
	for collection, filter := range map[string]bson.M{
		"carts": {"_id": cartID}, "orders": {"_id": orderID},
	} {
		var doc struct {
			Items []struct {
				Image string `bson:"image"`
			} `bson:"items"`
		}
		if err := database.Collection(collection).FindOne(ctx, filter).Decode(&doc); err != nil ||
			doc.Items[0].Image != moved || doc.Items[1].Image != kept {
			t.Fatalf("%s items not rewritten: %+v %v", collection, doc.Items, err)
		}
	}
	var receipt struct {
		Cart struct {
			Items []struct {
				Image string `bson:"image"`
			} `bson:"items"`
		} `bson:"cart"`
	}
	if err := database.Collection("checkout_requests").FindOne(ctx, bson.M{"_id": checkoutID}).Decode(&receipt); err != nil ||
		receipt.Cart.Items[0].Image != moved || receipt.Cart.Items[1].Image != kept {
		t.Fatalf("checkout receipt not rewritten: %+v %v", receipt.Cart.Items, err)
	}

	again, err := images.BackfillInlineImages(ctx, 5)
	if err != nil || again.Images != 0 || again.Documents != 0 || again.Failed != 1 {
		t.Fatalf("a second pass should change nothing: %+v %v", again, err)
	}
}

// TestImageUploadsToS3CompatibleStorage runs against the S3 mock in the
// integration Compose file (MEDIA_TEST_S3_ENDPOINT, for example
// localhost:19095).
func TestImageUploadsToS3CompatibleStorage(t *testing.T) {
	server, store, s3Config := newS3IntegrationServer(t)
	ctx := t.Context()
	seller := login(t, server, testSellerEmail, testPassword)
	response := server.upload(t, "/api/v1/seller/images", seller.Token, testPNG(t, 900, 600))
	requireSuccess(t, response, http.StatusCreated)
	var uploaded model.UploadedImage
	decodeJSON(t, response.Data, &uploaded)
	if !strings.HasPrefix(uploaded.URL, s3Config.PublicBaseURL+"/images/product/") {
		t.Fatalf("expected a bucket URL, got %+v", uploaded)
	}
	for _, reference := range []string{uploaded.URL, uploaded.ThumbnailURL} {
		key := strings.TrimPrefix(reference, s3Config.PublicBaseURL+"/")
		data, contentType, err := store.Get(ctx, key)
		if err != nil || contentType != "image/jpeg" {
			t.Fatalf("object %s: type=%q err=%v", key, contentType, err)
		}
		if _, err := jpeg.Decode(bytes.NewReader(data)); err != nil {
			t.Fatalf("object %s is not a JPEG: %v", key, err)
		}
	}
	// The local /media route is not served when files live in the bucket.
	local, err := server.client.Get(server.url + "/media/images/product/x.jpg")
	if err != nil {
		t.Fatalf("get local media: %v", err)
	}
	local.Body.Close()
	if local.StatusCode != http.StatusNotFound {
		t.Fatalf("expected 404 for local media with S3 storage, got %d", local.StatusCode)
	}
}

// newS3IntegrationServer starts the API with images in a fresh bucket of the
// integration S3 mock, skipping when MEDIA_TEST_S3_ENDPOINT is unset.
func newS3IntegrationServer(t *testing.T) (*integrationServer, *storage.S3ImageStore, storage.S3Config) {
	t.Helper()
	endpoint := strings.TrimSpace(os.Getenv("MEDIA_TEST_S3_ENDPOINT"))
	if endpoint == "" {
		t.Skip("MEDIA_TEST_S3_ENDPOINT is not set; use scripts/test-integration.ps1")
	}
	bucket := "media-" + strings.ToLower(strings.ReplaceAll(t.Name(), "_", "-")) + "-" + time.Now().Format("150405")
	s3Config := storage.S3Config{
		Endpoint: endpoint, Region: "us-east-1", Bucket: bucket,
		AccessKey: "integration", SecretKey: "integration-secret",
		PublicBaseURL: "http://" + endpoint + "/" + bucket,
	}
	store, err := storage.NewS3ImageStore(s3Config)
	if err != nil {
		t.Fatalf("create s3 store: %v", err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 60*time.Second)
	defer cancel()
	for {
		if err = store.EnsureBucket(ctx, s3Config.Region); err == nil {
			break
		}
		if ctx.Err() != nil {
			t.Fatalf("create bucket: %v", err)
		}
		time.Sleep(time.Second)
	}

	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.MediaStorage = "s3"
		cfg.MediaS3Endpoint = s3Config.Endpoint
		cfg.MediaS3Region = s3Config.Region
		cfg.MediaS3Bucket = s3Config.Bucket
		cfg.MediaS3AccessKey = s3Config.AccessKey
		cfg.MediaS3SecretKey = s3Config.SecretKey
		cfg.MediaS3UseSSL = false
		cfg.MediaPublicBaseURL = s3Config.PublicBaseURL
	})
	return server, store, s3Config
}

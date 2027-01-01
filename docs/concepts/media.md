# What does a product photo store in MongoDB?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A seller adds a product picture.

```mermaid
flowchart TD
    A["Process JPEG"] --> B["Thumbnail then full image"]
    B --> C["Return references"]
    B -->|Full upload fails| D["Storage error"]
```

## Follow the implementation

The API derives public picture names from the processed content and purpose, and uses random names for private photos in chats, returns and support requests. It writes a thumbnail first and returns image URLs and dimensions.

[image_usecase.go · L111–115](../../backend/internal/application/usecase/image_usecase.go#L111-L115)

```go
base := "images/" + purpose + "/" + name
fullKey, thumbKey := base+".jpg", base+"-thumb.jpg"
if err := u.store.Put(ctx, thumbKey, "image/jpeg", processed.Thumbnail); err != nil {
	return nil, errors.Join(domain.ErrImageStorage, err)
}
```

## Outcome and limits

A failed full upload can leave an unused thumbnail. Database backups do not contain the referenced files. Development uses local media and production requires object storage.

[image_usecase.go · L116–124](../../backend/internal/application/usecase/image_usecase.go#L116-L124)

```go
// The full image is written last: once its URL is reachable, so is the
// thumbnail derived from it.
if err := u.store.Put(ctx, fullKey, "image/jpeg", processed.Full); err != nil {
	return nil, errors.Join(domain.ErrImageStorage, err)
}
return &model.UploadedImage{
	URL: u.store.PublicURL(fullKey), ThumbnailURL: u.store.PublicURL(thumbKey),
	Width: processed.Width, Height: processed.Height,
}, nil
```

## Check it

Inspect the two Put calls and their error exits. Compare the return type with the local media volume before planning a restore.

[Read the local tests](../../backend/internal/application/usecase/image_usecase_test.go) for the scope of the assertions.

Related · [How do we distinguish an archive from a usable backup?](backups.md)

---

Previous · [Can another customer continue my support ticket?](support.md)

Next · [What remains after a moderator removes a chat message?](audit.md)

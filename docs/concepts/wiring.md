# How does a cart get a database and a payment service?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Service boundaries

A shopper sees one form even though its submission needs orders, inventory and payments.

```mermaid
flowchart TD
    A["MongoDB repositories"] --> B["Cart dependencies"]
    B --> C["Cart handler"]
```

## Follow the implementation

Dependency injection means the startup code supplies those collaborators explicitly.

[application.go · L90–95](../../backend/internal/app/application.go#L90-L95)

```go
productRepo := repository.NewProductRepository(mongoDB.Database)
cartRepo := repository.NewCartRepository(mongoDB.Database)
orderRepo := repository.NewOrderRepository(mongoDB.Database)
checkoutRequestRepo := repository.NewCheckoutRequestRepository(mongoDB.Database)
stockReservationRepo := repository.NewStockReservationRepository(mongoDB.Database)
inventoryMovementRepo := repository.NewInventoryMovementRepository(mongoDB.Database)
```

## Outcome and limits

The constructor chain adds sale claims, stock movements, shop rates, bundles and loyalty points. The handler gets payment preparation separately. A test double can omit collaborators, so a green isolated test alone cannot establish production wiring.

[application.go · L256–269](../../backend/internal/app/application.go#L256-L269)

```go
cartUsecase := usecase.NewCartUsecase(
	cartRepo,
	pricedProducts,
	userRepo,
	orderRepo,
	checkoutRequestRepo,
	stockReservationRepo,
	reservationTTL,
	txManager,
	couponUsecase,
).WithFlashSales(flashSaleRepo).WithInventoryMovements(inventoryMovementRepo).WithShippingRates(sellerProfileRepo).WithBundles(bundleRepo).
	WithPoints(pointsUsecase)
cartHandler := handler.NewCartHandler(cartUsecase, paymentUsecase)
paymentHandler := handler.NewPaymentHandler(paymentUsecase)
```

## Check it

[Integration evidence · application_integration_test.go](../../backend/internal/app/application_integration_test.go)

Find the same checkout repository in both construction paths. Check that shipping rates reach the cart before the handler is built.

Related · [Who decides whether an order can be placed?](architecture.md)

---

Previous · [Who decides whether an order can be placed?](architecture.md)

Next · [Can the site answer requests while background work stops?](process-roles.md)

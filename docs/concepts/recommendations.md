# Can one basket reveal what another person bought?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A customer looks for products frequently purchased together.

```mermaid
flowchart TD
    A["Paid baskets"] --> B["Distinct customers"]
    B --> C["Eligible related items"]
```

## Follow the implementation

The query examines a bounded set of paid checkouts over the last year and counts distinct customers.

[recommendation_repo.go · L16–22](../../backend/internal/adapter/mongodb/repository/recommendation_repo.go#L16-L22)

```go
	// orders "bought together" looks at.
	togetherDays   = 365
	togetherOrders = 1000
	// togetherCustomers keeps one person's basket private: a product is
	// suggested only when at least this many customers bought it as well.
	togetherCustomers = 2
)
```

## Outcome and limits

The co-purchase branch requires at least two customers. Similarity by price and category can still produce suggestions. Sold-out products are excluded and public results need client-side own-shop filtering.

[recommendation_repo.go · L79–87](../../backend/internal/adapter/mongodb/repository/recommendation_repo.go#L79-L87)

```go
	bson.D{{Key: "$group", Value: bson.M{
		"_id": bson.M{"product": "$items.product_id", "customer": "$customer_id"},
	}}},
	bson.D{{Key: "$group", Value: bson.M{"_id": "$_id.product", "customers": bson.M{"$sum": 1}}}},
	bson.D{{Key: "$match", Value: bson.M{"customers": bson.M{"$gte": togetherCustomers}}}},
	bson.D{{Key: "$sort", Value: bson.D{{Key: "customers", Value: -1}, {Key: "_id", Value: 1}}}},
	bson.D{{Key: "$limit", Value: limit}},
})
if err != nil {
```

## Check it

[Integration evidence · recommendation_integration_test.go](../../backend/internal/app/recommendation_integration_test.go)

Find the grouped customer count before the filter. Two purchases by a single customer must not meet the threshold.

Related · [Why might a large basket be slower than a product list?](batch-reads.md)

---

Previous · [Why does the app wait before suggesting products?](suggestions.md)

Next · [How can a limited coupon survive simultaneous checkouts?](coupons.md)

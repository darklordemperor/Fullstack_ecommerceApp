# How can a limited coupon survive simultaneous checkouts?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A customer submits two baskets using the same limited voucher.

```mermaid
flowchart TD
    A["Create counter if missing"] --> B["Compare reserved plus used"]
    B --> C["Claim allowance"]
    B -->|Allowance exhausted| D["Refuse reservation"]
```

## Follow the implementation

The repository first ensures a customer and coupon counter exists. An upsert creates a missing record.

[coupon_repo.go · L295–304](../../backend/internal/adapter/mongodb/repository/coupon_repo.go#L295-L304)

```go
_, err = r.userCounts.UpdateOne(
	ctx,
	bson.M{"coupon_id": coupon.ID, "user_id": userID},
	bson.M{"$setOnInsert": bson.M{
		"_id": model.NewID(), "coupon_id": coupon.ID, "user_id": userID,
		"reserved_count": int64(0), "used_count": int64(0),
		"created_at": now, "updated_at": now,
	}},
	options.UpdateOne().SetUpsert(true),
)
```

## Outcome and limits

The conditional increment runs separately because MongoDB disallows the expression in the upsert filter. Held and redeemed uses both consume capacity. Failed checkout must release its claim.

[coupon_repo.go · L308–320](../../backend/internal/adapter/mongodb/repository/coupon_repo.go#L308-L320)

```go
userResult, err := r.userCounts.UpdateOne(
	ctx,
	bson.M{
		"coupon_id": coupon.ID,
		"user_id":   userID,
		"$expr": bson.M{"$lt": bson.A{
			bson.M{"$add": bson.A{
				bson.M{"$ifNull": bson.A{"$reserved_count", 0}},
				bson.M{"$ifNull": bson.A{"$used_count", 0}},
			}},
			perUserLimit,
		}},
	},
```

## Check it

[Integration evidence · coupon_checkout_integration_test.go](../../backend/internal/app/coupon_checkout_integration_test.go)

Trace a limit of one with one reserved use. The less-than test fails even when the used count is still zero.

Related · [Who funds a discount across two shops?](coupon-stacking.md)

---

Previous · [Can one basket reveal what another person bought?](recommendations.md)

Next · [Can a seller preview a CSV before publishing?](product-import.md)

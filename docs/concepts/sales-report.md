# Which day gets a late-night sale?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Fulfillment and accounting

An administrator selects yesterday in Thailand.

```mermaid
flowchart TD
    A["Bangkok dates"] --> B["UTC window"]
    B --> C["Daily totals"]
```

## Follow the implementation

Both calendar endpoints count. The query converts midnight boundaries to UTC and stops before the next day. Omitting both dates selects 30 days.

[admin_sales_usecase.go · L35–42](../../backend/internal/application/usecase/admin_sales_usecase.go#L35-L42)

```go
func (r SalesRange) Days() int {
	return int(r.Last.Sub(r.First)/(24*time.Hour)) + 1
}

// Window is the UTC half-open interval the range covers.
func (r SalesRange) Window() model.SalesWindow {
	return model.SalesWindow{From: r.First.UTC(), To: r.Last.AddDate(0, 0, 1).UTC()}
}
```

## Outcome and limits

A reversed range or more than 366 days fails. Gross sales include paid orders later refunded. Refunds belong to their completion day, so subtracting today's refunds answers a different question.

[admin_sales_usecase.go · L48–65](../../backend/internal/application/usecase/admin_sales_usecase.go#L48-L65)

```go
func ParseSalesRange(from, to string, now time.Time) (SalesRange, error) {
	if from == "" && to == "" {
		local := now.In(bangkokTime)
		last := time.Date(local.Year(), local.Month(), local.Day(), 0, 0, 0, 0, bangkokTime)
		return SalesRange{First: last.AddDate(0, 0, 1-model.SalesReportDefaultDays), Last: last}, nil
	}
	first, err := parseSalesDate(from)
	if err != nil {
		return SalesRange{}, err
	}
	last, err := parseSalesDate(to)
	if err != nil {
		return SalesRange{}, err
	}
	r := SalesRange{First: first, Last: last}
	if last.Before(first) || r.Days() > model.SalesReportMaxDays {
		return SalesRange{}, domain.ErrInvalidSalesRange
	}
```

## Check it

Trace a single day through Days and the exclusive upper bound. Compare the date tests in admin_sales_usecase_test.go.

[Read the local tests](../../backend/internal/application/usecase/admin_sales_usecase_test.go) for the scope of the assertions.

Related · [Can a proxy retry a busy checkout?](load-balancing.md)

---

Previous · [When does a sale become withdrawable?](seller-ledger.md)

Next · [Why can a correct password still fail?](login.md)

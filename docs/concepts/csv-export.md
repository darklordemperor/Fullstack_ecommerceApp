# What if a shop name looks like a spreadsheet formula?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client integration and release

Arun exports seller totals from the Sales tab.

```mermaid
flowchart TD
    A["Report values"] --> B["Guard text and quote fields"]
    B --> C["CSV rows"]
```

## Follow the implementation

A shop name can contain punctuation with special meaning to a spreadsheet. The field writer adds an apostrophe to certain leading characters while preserving ordinary signed decimal numbers.

[sales-report.ts · L78–82](../../web_dashboard/src/app/features/admin/domain/sales-report.ts#L78-L82)

```typescript
export function csvField(value: string | number): string {
  let text = String(value);
  if (/^[=+\-@\t\r]/.test(text) && !/^-?\d+(\.\d+)?$/.test(text)) text = `'${text}`;
  return /[",\r\n]/.test(text) ? `"${text.replaceAll('"', '""')}"` : text;
}
```

## Outcome and limits

CSV quoting handles commas, quotes and line breaks separately. Quoting is a structural rule and does not by itself stop spreadsheet evaluation. The explicit prefix check has a finite character set.

[sales-report.ts · L84–87](../../web_dashboard/src/app/features/admin/domain/sales-report.ts#L84-L87)

```typescript
/** Rows as CSV text with CRLF line endings. */
export function toCsv(rows: readonly (readonly (string | number)[])[]): string {
  return rows.map((row) => row.map(csvField).join(',')).join('\r\n') + '\r\n';
}
```

## Check it

Trace a name containing a comma and a negative numeric adjustment through csvField. Compare the escaping tests before trusting a new export column.

Related · [Which day gets a late-night sale?](sales-report.md)

---

Previous · [Why does a second field appear after sign-in?](login-form.md)

Next · [Why did the shopping tabs disappear while scrolling?](floating-tabs.md)

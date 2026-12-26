package receipt

import (
	"fmt"
	"strconv"
	"strings"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

var _ domain.PackingSlipRenderer = (*Renderer)(nil)

// RenderPackingSlip renders the sheet for an order's parcel: where it goes,
// from which shop, and a box to tick per product. It shows no prices.
func (r *Renderer) RenderPackingSlip(slip model.PackingSlip) ([]byte, error) {
	text := labelsFor(slip.Language)
	order := slip.Order
	doc := &pdfDocument{
		title:   fmt.Sprintf("%s %s", text.packingSlip, order.ID.Hex()),
		created: order.CreatedAt,
	}
	l := r.layout(doc, text)
	shop := order.SellerName
	if strings.TrimSpace(shop) == "" {
		shop = r.storeName
	}
	l.slipHeader(shop)
	l.slipDetails(order)
	l.slipNote(order.CustomerNote)
	l.slipItems(order.Items)
	l.footers()
	content, err := doc.bytes()
	if err != nil {
		return nil, fmt.Errorf("render packing slip: %w", err)
	}
	return content, nil
}

// slipHeader is headed by the shop, whose name can be long.
func (l *layout) slipHeader(shop string) {
	l.writeRight(l.bold, l.text.packingSlip, 18, contentRight, l.y+2, ink)
	for _, line := range l.bold.wrap(shop, 18, 330) {
		l.write(l.bold, line, 18, margin, l.y, accent)
		l.y += lineHeight(l.bold, 18)
	}
	l.y += 14
	l.page.line(margin, l.y, contentRight, l.y, 0.8, rule)
	l.y += 16
}

func (l *layout) slipDetails(order model.Order) {
	left := l.y
	l.write(l.bold, l.text.deliverTo, 9, margin, left, muted)
	left += 16
	// Larger than on a receipt: this is what the packer reads.
	for i, line := range addressLines(order) {
		font := l.regular
		if i == 0 {
			font = l.bold
		}
		for _, wrapped := range font.wrap(line, 13, 250) {
			l.write(font, wrapped, 13, margin, left, ink)
			left += lineHeight(font, 13)
		}
	}
	right := l.y
	for _, fact := range [][2]string{
		{l.text.orderNo, order.ID.Hex()},
		{l.text.ordered, l.text.dateTime(order.CreatedAt)},
		{l.text.parcel, joinNonEmpty(" ", order.TrackingCarrier, order.TrackingNumber)},
	} {
		if fact[1] == "" {
			continue
		}
		l.write(l.regular, fact[0], 9, 320, right, muted)
		for _, line := range l.regular.wrap(fact[1], 9, 150) {
			l.writeRight(l.regular, line, 9, contentRight, right, ink)
			right += 16
		}
	}
	l.y = max(left, right) + 18
}

// slipNote shows what the customer wrote to the shop, above the products so
// that the packer reads it first.
func (l *layout) slipNote(note string) {
	if note == "" {
		return
	}
	l.write(l.bold, l.text.note, 9, margin, l.y, muted)
	l.y += 16
	for _, line := range l.regular.wrap(note, 12, contentRight-margin) {
		l.write(l.regular, line, 12, margin, l.y, ink)
		l.y += lineHeight(l.regular, 12)
	}
	l.y += 18
}

func (l *layout) slipItemHeader() {
	l.page.fillRect(margin, l.y, contentRight-margin, 24, band)
	top := l.y + 6
	l.write(l.bold, l.text.item, 9, margin+8, top, ink)
	l.writeRight(l.bold, l.text.qty, 9, unitRight, top, ink)
	l.writeRight(l.bold, l.text.packed, 9, contentRight-8, top, ink)
	l.y += 30
}

func (l *layout) slipItems(items []model.CartItem) {
	const nameWidth, box = 340.0, 12.0
	l.ensure(60)
	l.tableHeader = l.slipItemHeader
	l.slipItemHeader()
	units := 0
	for _, item := range items {
		units += item.Quantity
		name := l.bold.wrap(item.Name, 11, nameWidth)
		variant := item.VariantName
		if item.VariantSKU != "" {
			variant = joinNonEmpty(" · ", variant, l.text.sku+" "+item.VariantSKU)
		}
		detail := l.regular.wrap(variant, 10, nameWidth)
		if variant == "" {
			detail = nil
		}
		l.ensure(float64(len(name))*lineHeight(l.bold, 11) + float64(len(detail))*lineHeight(l.regular, 10) + 12)
		top := l.y
		for _, line := range name {
			l.write(l.bold, line, 11, margin+8, l.y, ink)
			l.y += lineHeight(l.bold, 11)
		}
		for _, line := range detail {
			l.write(l.regular, line, 10, margin+8, l.y, muted)
			l.y += lineHeight(l.regular, 10)
		}
		l.writeRight(l.bold, strconv.Itoa(item.Quantity), 13, unitRight, top, ink)
		left, right := contentRight-8-box, contentRight-8
		l.page.line(left, top+2, right, top+2, 0.8, ink)
		l.page.line(left, top+2+box, right, top+2+box, 0.8, ink)
		l.page.line(left, top+2, left, top+2+box, 0.8, ink)
		l.page.line(right, top+2, right, top+2+box, 0.8, ink)
		l.y += 6
		l.page.line(margin, l.y, contentRight, l.y, 0.5, rule)
		l.y += 6
	}
	l.tableHeader = nil
	l.ensure(24)
	l.writeRight(l.bold, fmt.Sprintf(l.text.units, units), 11, contentRight-8, l.y+4, ink)
}

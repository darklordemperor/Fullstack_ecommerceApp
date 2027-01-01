// Package receipt renders order receipts as PDF. Text is shaped with
// HarfBuzz (go-text/typesetting) and drawn by glyph id, so Thai vowels and
// tone marks sit where the font places them.
package receipt

import (
	"fmt"
	"strconv"
	"strings"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

const (
	margin       = 48.0
	contentRight = pageWidth - margin
	footerTop    = pageHeight - 56
)

var (
	ink    = rgb{0.12, 0.12, 0.15}
	muted  = rgb{0.42, 0.42, 0.48}
	accent = rgb{0.78, 0.22, 0.17}
	rule   = rgb{0.86, 0.85, 0.88}
	band   = rgb{0.97, 0.95, 0.95}
)

// Item table columns: right edges of the numeric columns.
const (
	itemWidth  = 250.0
	qtyRight   = 360.0
	unitRight  = 450.0
	totalRight = contentRight
)

// Renderer renders receipts. It is safe for concurrent use: fonts are
// parsed once and each render shapes text with its own faces.
type Renderer struct {
	storeName     string
	regular, bold *fontFile
}

var _ domain.ReceiptRenderer = (*Renderer)(nil)

// NewRenderer parses the embedded fonts. storeName heads every receipt.
func NewRenderer(storeName string) (*Renderer, error) {
	regular, err := parseFontFile("Prompt-Regular", promptRegular)
	if err != nil {
		return nil, err
	}
	bold, err := parseFontFile("Prompt-Bold", promptBold)
	if err != nil {
		return nil, err
	}
	return &Renderer{storeName: storeName, regular: regular, bold: bold}, nil
}

func (r *Renderer) RenderReceipt(receipt model.Receipt) ([]byte, error) {
	text := labelsFor(receipt.Language)
	doc := &pdfDocument{
		title:   fmt.Sprintf("%s %s", text.title, receipt.Order.ID.Hex()),
		created: receipt.IssuedAt,
	}
	l := r.layout(doc, text)
	l.header(r.storeName, text.title, text.notTaxInvoice)
	l.details(receipt.Order)
	l.items(receipt.Order.Items)
	l.totals(receipt.Order)
	l.closing(r.storeName, receipt)
	l.footers()
	content, err := doc.bytes()
	if err != nil {
		return nil, fmt.Errorf("render receipt: %w", err)
	}
	return content, nil
}

// layout starts a document's first page.
func (r *Renderer) layout(doc *pdfDocument, text labels) *layout {
	l := &layout{
		doc:     doc,
		regular: newFontUse(r.regular, "F1"),
		bold:    newFontUse(r.bold, "F2"),
		text:    text,
	}
	doc.fonts = []*fontUse{l.regular, l.bold}
	l.newPage()
	return l
}

// layout flows content down the pages; y is the top of the next block.
type layout struct {
	doc           *pdfDocument
	page          *pdfPage
	y             float64
	regular, bold *fontUse
	text          labels
	// tableHeader is repeated at the top of a page a table continues on.
	tableHeader func()
}

func (l *layout) newPage() {
	l.page = l.doc.addPage()
	l.page.fillRect(0, 0, pageWidth, 6, accent)
	l.y = margin
	if l.tableHeader != nil {
		l.tableHeader()
	}
}

// ensure starts a new page when a block of the given height would run
// into the footer.
func (l *layout) ensure(height float64) {
	if l.y+height > footerTop-12 {
		l.newPage()
	}
}

// write draws one line with its top at y; ascent places the baseline.
func (l *layout) write(f *fontUse, s string, size, x, top float64, color rgb) shapedText {
	shaped := f.shape(s)
	l.page.text(shaped, size, x, top+size*f.file.ascent/f.file.upem, color)
	return shaped
}

func (l *layout) writeRight(f *fontUse, s string, size, right, top float64, color rgb) {
	shaped := f.shape(s)
	l.page.text(shaped, size, right-shaped.widthAt(size), top+size*f.file.ascent/f.file.upem, color)
}

// lineHeight is the distance between baselines for a font size.
func lineHeight(f *fontUse, size float64) float64 {
	return size * (f.file.ascent - f.file.descent) / f.file.upem
}

func (l *layout) header(storeName, title, note string) {
	l.write(l.bold, storeName, 22, margin, l.y, accent)
	l.writeRight(l.bold, title, 18, contentRight, l.y+2, ink)
	l.writeRight(l.regular, note, 9, contentRight, l.y+30, muted)
	l.y += 56
	l.page.line(margin, l.y, contentRight, l.y, 0.8, rule)
	l.y += 16
}

// details prints the seller and delivery address on the left and the order
// facts on the right.
func (l *layout) details(order model.Order) {
	top := l.y
	left := l.y
	left = l.block(l.text.soldBy, []string{order.SellerName}, margin, left, 230)
	left += 10
	left = l.block(l.text.deliverTo, addressLines(order), margin, left, 230)

	facts := [][2]string{
		{l.text.orderNo, order.ID.Hex()},
		{l.text.ordered, l.text.dateTime(order.CreatedAt)},
	}
	if order.PaidAt != nil {
		facts = append(facts, [2]string{l.text.paid, l.text.dateTime(*order.PaidAt)})
	}
	facts = append(facts, [2]string{l.text.payment, providerName(order.PaymentProvider)})
	if order.PaymentReference != "" {
		facts = append(facts, [2]string{l.text.reference, order.PaymentReference})
	}
	if order.PaymentStatus == model.PaymentStatusRefunded || order.Status == model.OrderStatusRefunded {
		facts = append(facts, [2]string{l.text.status, l.text.refunded})
	}
	right := top
	for _, fact := range facts {
		l.write(l.regular, fact[0], 9, 310, right, muted)
		l.writeRight(l.regular, fact[1], 9, contentRight, right, ink)
		right += 16
	}
	l.y = max(left, right) + 18
}

// block prints a small label and wrapped lines, returning the next top.
func (l *layout) block(label string, lines []string, x, top, width float64) float64 {
	l.write(l.bold, label, 9, x, top, muted)
	top += 15
	for i, line := range lines {
		font := l.regular
		if i == 0 {
			font = l.bold
		}
		for _, wrapped := range font.wrap(line, 10, width) {
			l.write(font, wrapped, 10, x, top, ink)
			top += lineHeight(font, 10)
		}
	}
	return top
}

func addressLines(order model.Order) []string {
	address := order.ShippingAddress
	if address == nil {
		if strings.TrimSpace(order.DeliveryAddress) == "" {
			return []string{order.CustomerName}
		}
		return []string{order.CustomerName, order.DeliveryAddress}
	}
	lines := []string{address.RecipientName}
	if address.Phone != "" {
		lines = append(lines, address.Phone)
	}
	lines = append(lines, address.Line1)
	if address.Line2 != "" {
		lines = append(lines, address.Line2)
	}
	if area := joinNonEmpty(", ", address.Subdistrict, address.District); area != "" {
		lines = append(lines, area)
	}
	if region := joinNonEmpty(" ", address.Province, address.PostalCode); region != "" {
		lines = append(lines, region)
	}
	return lines
}

func joinNonEmpty(sep string, parts ...string) string {
	kept := parts[:0:0]
	for _, part := range parts {
		if strings.TrimSpace(part) != "" {
			kept = append(kept, part)
		}
	}
	return strings.Join(kept, sep)
}

func (l *layout) itemHeader() {
	l.page.fillRect(margin, l.y, contentRight-margin, 24, band)
	top := l.y + 6
	l.write(l.bold, l.text.item, 9, margin+8, top, ink)
	l.writeRight(l.bold, l.text.qty, 9, qtyRight, top, ink)
	l.writeRight(l.bold, l.text.unitPrice, 9, unitRight, top, ink)
	l.writeRight(l.bold, l.text.amount, 9, totalRight-8, top, ink)
	l.y += 30
}

func (l *layout) items(items []model.CartItem) {
	l.ensure(60)
	l.tableHeader = l.itemHeader
	l.itemHeader()
	for _, item := range items {
		name := l.regular.wrap(item.Name, 10, itemWidth)
		detail := itemDetail(item, l.text)
		height := float64(len(name))*lineHeight(l.regular, 10) + 10
		if detail != "" {
			height += lineHeight(l.regular, 8.5)
		}
		l.ensure(height)
		top := l.y
		for _, line := range name {
			l.write(l.regular, line, 10, margin+8, l.y, ink)
			l.y += lineHeight(l.regular, 10)
		}
		if detail != "" {
			l.write(l.regular, detail, 8.5, margin+8, l.y, muted)
			l.y += lineHeight(l.regular, 8.5)
		}
		l.writeRight(l.regular, strconv.Itoa(item.Quantity), 10, qtyRight, top, ink)
		l.writeRight(l.regular, baht(item.PriceSatang), 10, unitRight, top, ink)
		l.writeRight(l.regular, baht(item.LineTotalSatang()), 10, totalRight-8, top, ink)
		l.y += 6
		l.page.line(margin, l.y, contentRight, l.y, 0.5, rule)
		l.y += 4
	}
	l.tableHeader = nil
	l.y += 8
}

func itemDetail(item model.CartItem, text labels) string {
	parts := []string{}
	if item.VariantName != "" {
		parts = append(parts, item.VariantName)
	}
	if item.VariantSKU != "" {
		parts = append(parts, text.sku+" "+item.VariantSKU)
	}
	if !item.FlashSaleID.IsZero() && item.RegularPriceSatang > item.PriceSatang {
		parts = append(parts, fmt.Sprintf(text.flashSale, baht(item.RegularPriceSatang)))
	}
	if item.QuantityDiscountPercent > 0 {
		parts = append(parts, fmt.Sprintf(text.quantityDiscount, item.QuantityDiscountPercent, baht(item.RegularPriceSatang)))
	}
	if item.BundleDiscountSatang > 0 {
		parts = append(parts, fmt.Sprintf(text.bundleDiscount, baht(item.BundleDiscountSatang)))
	}
	return strings.Join(parts, " · ")
}

func (l *layout) totals(order model.Order) {
	rows := [][2]string{{l.text.subtotal, baht(order.SubtotalSatang)}}
	if order.SellerDiscountSatang > 0 {
		rows = append(rows, [2]string{l.text.shopDiscount, baht(-order.SellerDiscountSatang)})
	}
	if vouchers := order.PlatformDiscountSatang - order.PointsDiscountSatang; vouchers > 0 {
		rows = append(rows, [2]string{l.text.platformDiscount, baht(-vouchers)})
	}
	if order.PointsDiscountSatang > 0 {
		rows = append(rows, [2]string{l.text.points, baht(-order.PointsDiscountSatang)})
	}
	// Orders from before the seller/platform split carry only the total.
	if order.SellerDiscountSatang == 0 && order.PlatformDiscountSatang == 0 && order.DiscountSatang > 0 {
		rows = append(rows, [2]string{l.text.shopDiscount, baht(-order.DiscountSatang)})
	}
	shipping := l.text.free
	if order.ShippingCostSatang > 0 {
		shipping = baht(order.ShippingCostSatang)
	}
	rows = append(rows, [2]string{l.text.shipping, shipping})

	codes := couponCodes(order)
	l.ensure(float64(len(rows))*18 + 60)
	labelX := 330.0
	for _, row := range rows {
		l.write(l.regular, row[0], 10, labelX, l.y, muted)
		l.writeRight(l.regular, row[1], 10, totalRight-8, l.y, ink)
		l.y += 18
	}
	if codes != "" {
		l.write(l.regular, l.text.coupons+": "+codes, 8.5, labelX, l.y, muted)
		l.y += 16
	}
	l.y += 4
	l.page.line(labelX, l.y, contentRight, l.y, 0.8, ink)
	l.y += 8
	l.write(l.bold, l.text.total, 12, labelX, l.y, ink)
	l.writeRight(l.bold, baht(order.TotalSatang), 14, totalRight-8, l.y-2, accent)
	l.y += 34
}

func couponCodes(order model.Order) string {
	codes := []string{}
	for _, application := range order.CouponApplications {
		if application.Code != "" {
			codes = append(codes, application.Code)
		}
	}
	if len(codes) == 0 && order.CouponCode != "" {
		codes = append(codes, order.CouponCode)
	}
	return strings.Join(codes, ", ")
}

func (l *layout) closing(storeName string, receipt model.Receipt) {
	l.ensure(60)
	if receipt.Order.RefundedAt != nil {
		l.write(l.regular, fmt.Sprintf(l.text.refundedNote, l.text.dateTime(*receipt.Order.RefundedAt)),
			10, margin, l.y, accent)
		l.y += 22
	}
	l.write(l.bold, fmt.Sprintf(l.text.thanks, storeName), 11, margin, l.y, ink)
	l.y += 20
	for _, line := range l.regular.wrap(fmt.Sprintf(l.text.issued, l.text.dateTime(receipt.IssuedAt)), 9, contentRight-margin) {
		l.write(l.regular, line, 9, margin, l.y, muted)
		l.y += lineHeight(l.regular, 9)
	}
}

// footers numbers the pages once the page count is known.
func (l *layout) footers() {
	for i, page := range l.doc.pages {
		l.page = page
		l.page.line(margin, footerTop, contentRight, footerTop, 0.5, rule)
		l.writeRight(l.regular, fmt.Sprintf(l.text.page, i+1, len(l.doc.pages)), 8.5, contentRight, footerTop+8, muted)
	}
}

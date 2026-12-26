package receipt

import (
	"bytes"
	"compress/zlib"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func newTestRenderer(t *testing.T) *Renderer {
	t.Helper()
	renderer, err := NewRenderer("ShopApp")
	if err != nil {
		t.Fatalf("NewRenderer: %v", err)
	}
	return renderer
}

func sampleOrder(items int) model.Order {
	paid := time.Date(2026, 12, 6, 7, 5, 0, 0, time.UTC)
	order := model.Order{
		ID:                     model.NewID(),
		CustomerName:           "Test Customer",
		SellerName:             "ร้านเดโม่ Demo Seller Shop",
		SubtotalSatang:         0,
		SellerDiscountSatang:   5000,
		PlatformDiscountSatang: 2500,
		CouponApplications:     []model.OrderCouponApplication{{Code: "SHOP50"}, {Code: "WELCOME25"}},
		ShippingCostSatang:     4000,
		Status:                 model.OrderStatusPaid,
		PaymentStatus:          model.PaymentStatusPaid,
		PaymentProvider:        "mock",
		PaymentReference:       "mock_pi_0123456789",
		ShippingAddress: &model.ShippingAddress{
			RecipientName: "สมชาย ใจดี",
			Phone:         "0812345678",
			Line1:         "99/1 ถนนสุขุมวิท",
			Subdistrict:   "คลองเตยเหนือ",
			District:      "วัฒนา",
			Province:      "กรุงเทพมหานคร",
			PostalCode:    "10110",
		},
		PaidAt:    &paid,
		CreatedAt: paid.Add(-3 * time.Minute),
	}
	names := []string{
		"Wireless Noise-Cancelling Headphones",
		"เสื้อยืดคอตตอนพรีเมียม ผ้านุ่มใส่สบาย ระบายอากาศได้ดีเยี่ยม เหมาะกับทุกวัน",
		"น้ำผึ้งป่าแท้ ที่สุดของความหวาน ไม่ผสมน้ำตาล",
	}
	for i := range items {
		item := model.CartItem{
			Name:        names[i%len(names)],
			PriceSatang: int64(19900 + i*1000),
			Quantity:    1 + i%3,
		}
		if i%3 == 1 {
			item.VariantName, item.VariantSKU = "Size M", "TEE-M"
		}
		order.Items = append(order.Items, item)
		order.SubtotalSatang += item.PriceSatang * int64(item.Quantity)
	}
	order.DiscountSatang = order.SellerDiscountSatang + order.PlatformDiscountSatang
	order.TotalSatang = order.SubtotalSatang - order.DiscountSatang + order.ShippingCostSatang
	return order
}

func render(t *testing.T, renderer *Renderer, order model.Order, language string) []byte {
	t.Helper()
	content, err := renderer.RenderReceipt(model.Receipt{
		Order: order, Language: language, IssuedAt: time.Date(2026, 12, 6, 8, 0, 0, 0, time.UTC),
	})
	if err != nil {
		t.Fatalf("RenderReceipt: %v", err)
	}
	// RECEIPT_SAMPLE_DIR keeps the PDFs for a visual check.
	if dir := os.Getenv("RECEIPT_SAMPLE_DIR"); dir != "" {
		name := filepath.Join(dir, fmt.Sprintf("%s-%s-%d.pdf", t.Name(), language, len(order.Items)))
		if err := os.WriteFile(name, content, 0o600); err != nil {
			t.Fatal(err)
		}
	}
	return content
}

var objectHeader = regexp.MustCompile(`^(\d+) 0 obj`)

// checkStructure verifies the header, trailer and that every xref offset
// points at the object it names.
func checkStructure(t *testing.T, content []byte) {
	t.Helper()
	if !bytes.HasPrefix(content, []byte("%PDF-1.7\n")) || !bytes.HasSuffix(content, []byte("%%EOF\n")) {
		t.Fatal("missing PDF header or trailer")
	}
	start := bytes.LastIndex(content, []byte("startxref\n"))
	xrefAt, err := strconv.Atoi(strings.TrimSpace(strings.Split(string(content[start+10:]), "\n")[0]))
	if err != nil || !bytes.HasPrefix(content[xrefAt:], []byte("xref\n")) {
		t.Fatalf("startxref does not point at the xref table (%v)", err)
	}
	lines := strings.Split(string(content[xrefAt:]), "\n")
	count, _ := strconv.Atoi(strings.Fields(lines[1])[1])
	for id := 1; id < count; id++ {
		offset, _ := strconv.Atoi(strings.Fields(lines[2+id])[0])
		match := objectHeader.FindSubmatch(content[offset:])
		if match == nil || string(match[1]) != strconv.Itoa(id) {
			t.Fatalf("xref entry %d points at %q", id, content[offset:min(offset+12, len(content))])
		}
	}
}

// streams returns every stream's decompressed content.
func streams(t *testing.T, content []byte) []string {
	t.Helper()
	var out []string
	for rest := content; ; {
		start := bytes.Index(rest, []byte("stream\n"))
		if start < 0 {
			return out
		}
		rest = rest[start+7:]
		end := bytes.Index(rest, []byte("\nendstream"))
		reader, err := zlib.NewReader(bytes.NewReader(rest[:end]))
		if err != nil {
			t.Fatalf("stream is not zlib: %v", err)
		}
		data, err := io.ReadAll(reader)
		if err != nil {
			t.Fatal(err)
		}
		out = append(out, string(data))
		rest = rest[end+len("\nendstream"):]
	}
}

func TestRenderReceiptWritesAValidPDF(t *testing.T) {
	renderer := newTestRenderer(t)
	for _, language := range []string{model.ReceiptLanguageEnglish, model.ReceiptLanguageThai} {
		content := render(t, renderer, sampleOrder(3), language)
		checkStructure(t, content)
		if pages := bytes.Count(content, []byte("/Type /Page ")); pages != 1 {
			t.Fatalf("%s: %d pages, want 1", language, pages)
		}
		if !bytes.Contains(content, []byte("/FontFile2")) || !bytes.Contains(content, []byte("/Identity-H")) {
			t.Fatalf("%s: fonts are not embedded", language)
		}
	}
}

func TestRenderReceiptMapsGlyphsBackToText(t *testing.T) {
	content := render(t, newTestRenderer(t), sampleOrder(3), model.ReceiptLanguageThai)
	joined := strings.Join(streams(t, content), "\n")
	// ToUnicode entries for ใ (0E43) and the tone mark ่ (0E48) prove Thai
	// text can be copied out of the receipt.
	for _, want := range []string{"<0E43>", "<0E48>", "<0E3F>"} {
		if !strings.Contains(joined, want) {
			t.Errorf("ToUnicode map lacks %s", want)
		}
	}
}

func TestRenderReceiptBreaksLongOrdersAcrossPages(t *testing.T) {
	content := render(t, newTestRenderer(t), sampleOrder(40), model.ReceiptLanguageEnglish)
	checkStructure(t, content)
	pages := bytes.Count(content, []byte("/Type /Page "))
	if pages < 2 {
		t.Fatalf("%d pages for 40 items, want at least 2", pages)
	}
}

func TestShapeStacksThaiToneMarkAboveVowel(t *testing.T) {
	renderer := newTestRenderer(t)
	use := newFontUse(renderer.regular, "F1")
	alone := use.shape("ท่")    // tone mark directly on the consonant
	stacked := use.shape("ที่") // tone mark above the upper vowel
	if len(alone.glyphs) != 2 || len(stacked.glyphs) != 3 {
		t.Fatalf("glyph counts %d and %d, want 2 and 3", len(alone.glyphs), len(stacked.glyphs))
	}
	// Mark positioning moves the tone mark up when a vowel sits below it;
	// a renderer without shaping would draw both marks at the same height.
	if stacked.glyphs[2].y <= alone.glyphs[1].y && stacked.glyphs[2].id == alone.glyphs[1].id {
		t.Fatalf("tone mark not raised over the vowel: alone y=%v, stacked y=%v", alone.glyphs[1].y, stacked.glyphs[2].y)
	}
}

func TestWrapKeepsThaiMarksWithTheirConsonant(t *testing.T) {
	use := newFontUse(newTestRenderer(t).regular, "F1")
	text := "น้ำผึ้งป่าแท้ที่สุดของความหวานไม่ผสมน้ำตาลน้ำผึ้งป่าแท้ที่สุดของความหวาน"
	lines := use.wrap(text, 10, 80)
	if len(lines) < 2 {
		t.Fatalf("expected the text to wrap, got %q", lines)
	}
	if strings.Join(lines, "") != text {
		t.Fatalf("wrapping lost text: %q", lines)
	}
	for _, line := range lines {
		first := []rune(line)[0]
		if isCombining(first) {
			t.Fatalf("line starts with a combining mark: %q", line)
		}
		if width := use.shape(line).widthAt(10); width > 80.01 {
			t.Fatalf("line %q is %.1fpt wide", line, width)
		}
	}
}

func TestWrapBreaksAtSpaces(t *testing.T) {
	use := newFontUse(newTestRenderer(t).regular, "F1")
	lines := use.wrap("Wireless Noise-Cancelling Headphones with extra cushions", 10, 120)
	for _, line := range lines {
		if strings.HasPrefix(line, " ") || strings.HasSuffix(line, " ") {
			t.Fatalf("line keeps a breaking space: %q", line)
		}
	}
	if got := strings.Join(lines, " "); got != "Wireless Noise-Cancelling Headphones with extra cushions" {
		t.Fatalf("wrapping changed the words: %q", got)
	}
}

func TestBahtAndDates(t *testing.T) {
	for satang, want := range map[int64]string{0: "฿0.00", 5: "฿0.05", 123456789: "฿1,234,567.89", -5000: "-฿50.00"} {
		if got := baht(satang); got != want {
			t.Errorf("baht(%d) = %q, want %q", satang, got, want)
		}
	}
	at := time.Date(2026, 12, 31, 18, 30, 0, 0, time.UTC) // 01:30 on 1 Jan in Bangkok
	if got := english.dateTime(at); got != "1 Jan 2027, 01:30" {
		t.Errorf("english date = %q", got)
	}
	if got := thai.dateTime(at); got != "1 ม.ค. 2570, 01:30" {
		t.Errorf("thai date = %q", got)
	}
}

func TestRenderReceiptFallsBackToTheLegacyAddress(t *testing.T) {
	order := sampleOrder(1)
	order.ShippingAddress = nil
	order.DeliveryAddress = "12 Legacy Road, Bangkok"
	if got := addressLines(order); len(got) != 2 || got[1] != "12 Legacy Road, Bangkok" {
		t.Fatalf("addressLines = %q", got)
	}
	checkStructure(t, render(t, newTestRenderer(t), order, model.ReceiptLanguageEnglish))
}

func TestPackingSlipRendersEveryItemWithoutPrices(t *testing.T) {
	renderer := newTestRenderer(t)
	for _, language := range []string{"en", "th"} {
		for _, items := range []int{2, 40} {
			order := sampleOrder(items)
			order.TrackingCarrier, order.TrackingNumber = "Thailand Post", "EF123456789TH"
			order.CustomerNote = strings.Repeat("ฝากไว้ที่ป้อมยามได้เลยค่ะ Leave it at the front desk. ", 5)
			content, err := renderer.RenderPackingSlip(model.PackingSlip{Order: order, Language: language})
			if err != nil {
				t.Fatal(err)
			}
			checkStructure(t, content)
			pages := bytes.Count(content, []byte("/Type /Page "))
			if items == 40 && pages < 2 {
				t.Errorf("%d items on %d page(s)", items, pages)
			}
			if dir := os.Getenv("RECEIPT_SAMPLE_DIR"); dir != "" {
				name := filepath.Join(dir, fmt.Sprintf("slip-%s-%d.pdf", language, items))
				if err := os.WriteFile(name, content, 0o600); err != nil {
					t.Fatal(err)
				}
			}
		}
	}
	// The baht sign belongs to prices only, and fonts embed just the glyphs used.
	slip, err := renderer.RenderPackingSlip(model.PackingSlip{Order: sampleOrder(3), Language: "en"})
	if err != nil {
		t.Fatal(err)
	}
	if unicodeMaps := strings.Join(streams(t, slip), "\n"); strings.Contains(unicodeMaps, "<0E3F>") {
		t.Error("the slip shows a price")
	}
}

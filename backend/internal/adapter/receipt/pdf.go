package receipt

import (
	"bytes"
	"compress/zlib"
	"fmt"
	"slices"
	"strconv"
	"strings"
	"time"
	"unicode/utf16"

	"github.com/go-text/typesetting/font"
)

// A4 in PDF points.
const (
	pageWidth  = 595.28
	pageHeight = 841.89
)

type rgb struct{ r, g, b float64 }

func (c rgb) String() string { return num(c.r) + " " + num(c.g) + " " + num(c.b) }

// pdfPage collects one page's drawing operators. Coordinates are measured
// from the top-left corner, as layouts usually think, and flipped on output.
type pdfPage struct{ ops bytes.Buffer }

func (p *pdfPage) text(t shapedText, size, x, top float64, color rgb) {
	if len(t.glyphs) == 0 {
		return
	}
	scale := size / t.font.file.upem
	baseline := pageHeight - top
	fmt.Fprintf(&p.ops, "BT /%s %s Tf %s rg\n", t.font.resource, num(size), color)
	for _, glyph := range t.glyphs {
		fmt.Fprintf(&p.ops, "1 0 0 1 %s %s Tm <%04X> Tj\n",
			num(x+glyph.x*scale), num(baseline+glyph.y*scale), uint16(glyph.id))
	}
	p.ops.WriteString("ET\n")
}

func (p *pdfPage) fillRect(x, top, width, height float64, color rgb) {
	fmt.Fprintf(&p.ops, "%s rg %s %s %s %s re f\n",
		color, num(x), num(pageHeight-top-height), num(width), num(height))
}

func (p *pdfPage) line(x1, y1, x2, y2, width float64, color rgb) {
	fmt.Fprintf(&p.ops, "%s RG %s w %s %s m %s %s l S\n",
		color, num(width), num(x1), num(pageHeight-y1), num(x2), num(pageHeight-y2))
}

// pdfDocument writes a PDF 1.7 file with embedded TrueType fonts addressed
// by glyph id (Type0, Identity-H), so shaped glyphs are drawn exactly.
type pdfDocument struct {
	title   string
	created time.Time
	fonts   []*fontUse
	pages   []*pdfPage
}

func (d *pdfDocument) addPage() *pdfPage {
	page := &pdfPage{}
	d.pages = append(d.pages, page)
	return page
}

type pdfWriter struct {
	out     bytes.Buffer
	offsets []int
}

// reserve allocates an object number before its content is known.
func (w *pdfWriter) reserve() int {
	w.offsets = append(w.offsets, 0)
	return len(w.offsets)
}

func (w *pdfWriter) object(id int, body string) {
	w.offsets[id-1] = w.out.Len()
	fmt.Fprintf(&w.out, "%d 0 obj\n%s\nendobj\n", id, body)
}

func (w *pdfWriter) stream(id int, dict string, data []byte) error {
	var packed bytes.Buffer
	zw := zlib.NewWriter(&packed)
	if _, err := zw.Write(data); err != nil {
		return err
	}
	if err := zw.Close(); err != nil {
		return err
	}
	w.offsets[id-1] = w.out.Len()
	fmt.Fprintf(&w.out, "%d 0 obj\n<< %s /Filter /FlateDecode /Length %d >>\nstream\n", id, dict, packed.Len())
	w.out.Write(packed.Bytes())
	w.out.WriteString("\nendstream\nendobj\n")
	return nil
}

func (d *pdfDocument) bytes() ([]byte, error) {
	w := &pdfWriter{}
	w.out.WriteString("%PDF-1.7\n%\xE2\xE3\xCF\xD3\n")
	catalog, pagesID, info := w.reserve(), w.reserve(), w.reserve()

	fontRefs := make([]string, 0, len(d.fonts))
	for _, use := range d.fonts {
		id, err := d.writeFont(w, use)
		if err != nil {
			return nil, err
		}
		fontRefs = append(fontRefs, fmt.Sprintf("/%s %d 0 R", use.resource, id))
	}
	resources := "<< /Font << " + strings.Join(fontRefs, " ") + " >> >>"

	kids := make([]string, 0, len(d.pages))
	for _, page := range d.pages {
		pageID, contentID := w.reserve(), w.reserve()
		if err := w.stream(contentID, "", page.ops.Bytes()); err != nil {
			return nil, err
		}
		w.object(pageID, fmt.Sprintf(
			"<< /Type /Page /Parent %d 0 R /MediaBox [0 0 %s %s] /Resources %s /Contents %d 0 R >>",
			pagesID, num(pageWidth), num(pageHeight), resources, contentID))
		kids = append(kids, fmt.Sprintf("%d 0 R", pageID))
	}
	w.object(pagesID, fmt.Sprintf("<< /Type /Pages /Kids [%s] /Count %d >>", strings.Join(kids, " "), len(kids)))
	w.object(catalog, fmt.Sprintf("<< /Type /Catalog /Pages %d 0 R >>", pagesID))
	w.object(info, fmt.Sprintf("<< /Title %s /Producer (ShopApp receipts) /CreationDate (D:%s) >>",
		textString(d.title), d.created.UTC().Format("20060102150405Z")))

	xref := w.out.Len()
	fmt.Fprintf(&w.out, "xref\n0 %d\n0000000000 65535 f \n", len(w.offsets)+1)
	for _, offset := range w.offsets {
		fmt.Fprintf(&w.out, "%010d 00000 n \n", offset)
	}
	fmt.Fprintf(&w.out, "trailer\n<< /Size %d /Root %d 0 R /Info %d 0 R >>\nstartxref\n%d\n%%%%EOF\n",
		len(w.offsets)+1, catalog, info, xref)
	return w.out.Bytes(), nil
}

// writeFont embeds the whole font file. Subsetting would shrink the PDF but
// a receipt is downloaded rarely, and the full file is simpler to trust.
func (d *pdfDocument) writeFont(w *pdfWriter, use *fontUse) (int, error) {
	file := use.file
	type0, cidFont, descriptor, fontFile, toUnicode := w.reserve(), w.reserve(), w.reserve(), w.reserve(), w.reserve()
	units := func(v float64) string { return num(v * 1000 / file.upem) }

	if err := w.stream(fontFile, fmt.Sprintf("/Length1 %d", len(file.data)), file.data); err != nil {
		return 0, err
	}
	w.object(descriptor, fmt.Sprintf(
		"<< /Type /FontDescriptor /FontName /%s /Flags 32 /FontBBox [%s %s %s %s] /ItalicAngle 0 "+
			"/Ascent %s /Descent %s /CapHeight %s /StemV 80 /FontFile2 %d 0 R >>",
		file.name, units(float64(file.bbox[0])), units(float64(file.bbox[1])),
		units(float64(file.bbox[2])), units(float64(file.bbox[3])),
		units(file.ascent), units(file.descent), units(file.ascent), fontFile))

	ids := make([]font.GID, 0, len(use.glyphs))
	for id := range use.glyphs {
		ids = append(ids, id)
	}
	slices.Sort(ids)
	var widths strings.Builder
	for _, id := range ids {
		fmt.Fprintf(&widths, "%d [%s] ", id, units(float64(use.face.HorizontalAdvance(id))))
	}
	w.object(cidFont, fmt.Sprintf(
		"<< /Type /Font /Subtype /CIDFontType2 /BaseFont /%s "+
			"/CIDSystemInfo << /Registry (Adobe) /Ordering (Identity) /Supplement 0 >> "+
			"/FontDescriptor %d 0 R /CIDToGIDMap /Identity /DW 1000 /W [%s] >>",
		file.name, descriptor, strings.TrimSpace(widths.String())))
	if err := w.stream(toUnicode, "", toUnicodeCMap(ids, use.glyphs)); err != nil {
		return 0, err
	}
	w.object(type0, fmt.Sprintf(
		"<< /Type /Font /Subtype /Type0 /BaseFont /%s /Encoding /Identity-H "+
			"/DescendantFonts [%d 0 R] /ToUnicode %d 0 R >>",
		file.name, cidFont, toUnicode))
	return type0, nil
}

// toUnicodeCMap lets viewers copy and search the text drawn by glyph id.
func toUnicodeCMap(ids []font.GID, text map[font.GID][]rune) []byte {
	var b bytes.Buffer
	b.WriteString("/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n" +
		"/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n" +
		"/CMapName /Adobe-Identity-UCS def\n/CMapType 2 def\n" +
		"1 begincodespacerange\n<0000> <FFFF>\nendcodespacerange\n")
	mapped := make([]font.GID, 0, len(ids))
	for _, id := range ids {
		if len(text[id]) > 0 {
			mapped = append(mapped, id)
		}
	}
	for chunk := range slices.Chunk(mapped, 100) {
		fmt.Fprintf(&b, "%d beginbfchar\n", len(chunk))
		for _, id := range chunk {
			var hex strings.Builder
			for _, unit := range utf16.Encode(text[id]) {
				fmt.Fprintf(&hex, "%04X", unit)
			}
			fmt.Fprintf(&b, "<%04X> <%s>\n", uint16(id), hex.String())
		}
		b.WriteString("endbfchar\n")
	}
	b.WriteString("endcmap\nCMapName currentdict /CMap defineresource pop\nend\nend\n")
	return b.Bytes()
}

// textString encodes a PDF text string as UTF-16BE, which covers Thai.
func textString(s string) string {
	var b strings.Builder
	b.WriteString("<FEFF")
	for _, unit := range utf16.Encode([]rune(s)) {
		fmt.Fprintf(&b, "%04X", unit)
	}
	b.WriteString(">")
	return b.String()
}

// num formats a coordinate with at most two decimals and no exponent.
func num(v float64) string {
	s := strconv.FormatFloat(v, 'f', 2, 64)
	s = strings.TrimRight(strings.TrimRight(s, "0"), ".")
	if s == "" || s == "-0" {
		return "0"
	}
	return s
}

package receipt

import (
	"bytes"
	_ "embed"
	"encoding/binary"
	"errors"
	"fmt"
	"unicode"

	"github.com/go-text/typesetting/di"
	"github.com/go-text/typesetting/font"
	ot "github.com/go-text/typesetting/font/opentype"
	"github.com/go-text/typesetting/language"
	"github.com/go-text/typesetting/shaping"
	"golang.org/x/image/math/fixed"
)

// Prompt (SIL Open Font License 1.1, see fonts/OFL.txt) covers Thai and
// Latin, so one family renders product names in either language.
var (
	//go:embed fonts/Prompt-Regular.ttf
	promptRegular []byte
	//go:embed fonts/Prompt-Bold.ttf
	promptBold []byte
)

// fontFile is a parsed font shared by every render. *font.Font is safe for
// concurrent use; the faces made from it are not, so each render makes its
// own.
type fontFile struct {
	name    string // PDF BaseFont name
	data    []byte
	font    *font.Font
	upem    float64
	ascent  float64 // font units
	descent float64 // font units, negative
	bbox    [4]int  // font units
	runeOf  map[font.GID]rune
}

// reverseCharacterMap finds the character each glyph is drawn for, taking
// the lowest code point when several share a glyph (space before no-break
// space).
func reverseCharacterMap(face *font.Face) map[font.GID]rune {
	runeOf := map[font.GID]rune{}
	for r := rune(0x20); r <= 0xFFFF; r++ {
		if r >= 0xD800 && r <= 0xDFFF {
			continue
		}
		if id, ok := face.NominalGlyph(r); ok {
			if _, taken := runeOf[id]; !taken {
				runeOf[id] = r
			}
		}
	}
	return runeOf
}

func parseFontFile(name string, data []byte) (*fontFile, error) {
	loader, err := ot.NewLoader(bytes.NewReader(data))
	if err != nil {
		return nil, fmt.Errorf("load font %s: %w", name, err)
	}
	parsed, err := font.NewFont(loader)
	if err != nil {
		return nil, fmt.Errorf("parse font %s: %w", name, err)
	}
	bbox, err := headBBox(data)
	if err != nil {
		return nil, fmt.Errorf("font %s: %w", name, err)
	}
	file := &fontFile{name: name, data: data, font: parsed, upem: float64(parsed.Upem()), bbox: bbox}
	face := font.NewFace(parsed)
	file.runeOf = reverseCharacterMap(face)
	extents, ok := face.FontHExtents()
	if !ok {
		return nil, fmt.Errorf("font %s has no horizontal metrics", name)
	}
	file.ascent, file.descent = float64(extents.Ascender), float64(extents.Descender)
	return file, nil
}

// headBBox reads the font bounding box from the TrueType head table.
func headBBox(data []byte) ([4]int, error) {
	if len(data) < 12 {
		return [4]int{}, errors.New("font file too short")
	}
	tables := int(binary.BigEndian.Uint16(data[4:6]))
	for i := range tables {
		record := 12 + i*16
		if record+16 > len(data) {
			break
		}
		if string(data[record:record+4]) != "head" {
			continue
		}
		offset := int(binary.BigEndian.Uint32(data[record+8 : record+12]))
		if offset+44 > len(data) {
			break
		}
		value := func(at int) int { return int(int16(binary.BigEndian.Uint16(data[offset+at : offset+at+2]))) }
		return [4]int{value(36), value(38), value(40), value(42)}, nil
	}
	return [4]int{}, errors.New("font has no head table")
}

// fontUse is one font as used by one document: the face that shapes its
// text and the glyphs it drew, for the PDF width and ToUnicode tables.
type fontUse struct {
	file     *fontFile
	resource string // PDF resource name, e.g. F1
	face     *font.Face
	shaper   shaping.HarfbuzzShaper
	segments shaping.Segmenter
	glyphs   map[font.GID][]rune
}

func newFontUse(file *fontFile, resource string) *fontUse {
	return &fontUse{file: file, resource: resource, face: font.NewFace(file.font), glyphs: map[font.GID][]rune{}}
}

func (f *fontUse) ResolveFace(rune) *font.Face { return f.face }

// placedGlyph is one glyph and its pen position, in font units from the
// start of the text.
type placedGlyph struct {
	id   font.GID
	x, y float64
}

// shapedText is a single line of text ready to draw.
type shapedText struct {
	font   *fontUse
	glyphs []placedGlyph
	width  float64 // font units
}

// widthAt returns the width in points at the given font size.
func (t shapedText) widthAt(size float64) float64 { return t.width * size / t.font.file.upem }

// shape lays out one line. HarfBuzz positions Thai vowels and tone marks
// (GPOS mark-to-base and mark-to-mark), which a PDF library that maps runes
// straight to glyphs cannot do.
func (f *fontUse) shape(text string) shapedText {
	runes := []rune(text)
	out := shapedText{font: f}
	if len(runes) == 0 {
		return out
	}
	input := shaping.Input{
		Text:      runes,
		RunStart:  0,
		RunEnd:    len(runes),
		Direction: di.DirectionLTR,
		Face:      f.face,
		Size:      fixed.I(int(f.file.upem)),
		Language:  language.NewLanguage("th"),
	}
	for _, run := range f.segments.Split(input, f) {
		shaped := f.shaper.Shape(run)
		for i, glyph := range shaped.Glyphs {
			out.glyphs = append(out.glyphs, placedGlyph{
				id: glyph.GlyphID,
				x:  out.width + fromFixed(glyph.XOffset),
				y:  fromFixed(glyph.YOffset),
			})
			out.width += fromFixed(glyph.Advance)
			if i == 0 || shaped.Glyphs[i-1].TextIndex() != glyph.TextIndex() {
				f.recordCluster(shaped.Glyphs[i:], runes)
			}
		}
	}
	return out
}

// recordCluster remembers which text the glyphs of one cluster stand for,
// so text copied out of the PDF matches the order. A glyph that the font
// maps from a character stands for that character everywhere (a Thai sara
// am drawn as nikhahit plus sara aa copies as those two); a glyph the
// shaper substituted carries the cluster's remaining characters.
func (f *fontUse) recordCluster(glyphs []shaping.Glyph, runes []rune) {
	first := glyphs[0]
	cluster := runes[first.TextIndex():min(first.TextIndex()+first.RunesCount(), len(runes))]
	covered := map[rune]bool{}
	var substituted []font.GID
	for _, glyph := range glyphs {
		if glyph.TextIndex() != first.TextIndex() {
			break
		}
		if r, ok := f.file.runeOf[glyph.GlyphID]; ok {
			f.glyphs[glyph.GlyphID] = []rune{r}
			covered[r] = true
			continue
		}
		substituted = append(substituted, glyph.GlyphID)
	}
	var rest []rune
	for _, r := range cluster {
		if !covered[r] {
			rest = append(rest, r)
		}
	}
	for i, id := range substituted {
		if _, seen := f.glyphs[id]; seen {
			continue
		}
		if i == 0 {
			f.glyphs[id] = rest
		} else {
			f.glyphs[id] = nil
		}
	}
}

func fromFixed(value fixed.Int26_6) float64 { return float64(value) / 64 }

// wrap splits text into lines no wider than maxWidth points. It breaks at
// spaces when it can; a word longer than a line (Thai is written without
// spaces) breaks between grapheme clusters, never before a combining mark.
func (f *fontUse) wrap(text string, size, maxWidth float64) []string {
	if f.shape(text).widthAt(size) <= maxWidth {
		return []string{text}
	}
	var lines []string
	line := []rune{}
	lastSpace := -1
	for _, r := range text {
		if r == '\n' {
			lines, line, lastSpace = append(lines, string(line)), line[:0:0], -1
			continue
		}
		candidate := append(append([]rune(nil), line...), r)
		if len(line) > 0 && !isCombining(r) && f.shape(string(candidate)).widthAt(size) > maxWidth {
			if lastSpace > 0 && r != ' ' {
				lines = append(lines, string(line[:lastSpace]))
				line = append([]rune(nil), line[lastSpace+1:]...)
			} else {
				lines = append(lines, string(line))
				line = line[:0:0]
			}
			lastSpace = -1
			if r == ' ' {
				continue
			}
			candidate = append(append([]rune(nil), line...), r)
		}
		if r == ' ' {
			lastSpace = len(candidate) - 1
		}
		line = candidate
	}
	if len(line) > 0 {
		lines = append(lines, string(line))
	}
	return lines
}

// isCombining reports runes that attach to the previous character, such as
// Thai above/below vowels and tone marks.
func isCombining(r rune) bool { return unicode.Is(unicode.Mn, r) }

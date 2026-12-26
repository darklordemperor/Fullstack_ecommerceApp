package repository

import (
	"fmt"
	"strings"
	"testing"
)

func thaiNames(names ...string) []thaiText {
	texts := make([]thaiText, len(names))
	for i, name := range names {
		texts[i] = newThaiText(name)
	}
	return texts
}

func TestThaiSearchIsCorrectedByTheNamesInTheCatalog(t *testing.T) {
	names := thaiNames(
		"เสื้อยืดสีขาว ผ้าฝ้าย\nแฟชั่น", "เสื้อเชิ้ตสีฟ้า\nแฟชั่น", "กางเกงผู้ชายขาสั้น\nแฟชั่น",
		"โคมไฟตั้งโต๊ะ ทองเหลือง\nบ้าน", "โคมไฟติดผนัง\nบ้าน", "กระเป๋าเป้หนัง\nแฟชั่น",
		"รองเท้าวิ่ง Nike\nกีฬา", "หูฟังบลูทูธ\nอิเล็กทรอนิกส์", "ข้าวหอมมะลิ 5 กก.\nอาหาร",
	)
	for _, tt := range []struct{ name, search, want string }{
		{"a missing tone mark", "กระเปาเป้", "กระเป๋าเป้"},
		{"the wrong tone mark", "เสื่อยืด", "เสื้อยืด"},
		{"the wrong vowel", "โคมไฟตั้งโต้ะ", "โคมไฟตั้งโต๊ะ"},
		{"a letter too many", "หูฟังงบลูทูธ", "หูฟังบลูทูธ"},
		{"two letters swapped", "ข้าวหมอมะลิ", "ข้าวหอมมะลิ"},
		{"words in another order", "กางเกงขาสั้นผู้ชาย", "กางเกง ขาสั้น ผู้ชาย"},
		{"words from two parts", "เสื้อยืดผ้าฝ้าย", "เสื้อยืด ผ้าฝ้าย"},
		{"a space the name has", "เสื้อยืดสีขาวผ้าฝ้าย", "เสื้อยืดสีขาว ผ้าฝ้าย"},
		{"a typo and another order", "ผ้าฝายเสื้อยืด", "ผ้าฝ้าย เสื้อยืด"},
		{"Thai and Latin together", "nikeรองเท้าวิ่ง", "nike รองเท้าวิ่ง"},
		{"other terms stay", "Nike รองเท้าวิง", "Nike รองเท้าวิ่ง"},
		{"already right", "โคมไฟ", ""},
		{"not in the catalog", "ตู้เย็นสองประตู", ""},
		{"too short to guess", "หมี", ""},
		{"only letters in common", "กาแฟดำเข้ม", ""},
		{"no Thai at all", "lamp", ""},
	} {
		t.Run(tt.name, func(t *testing.T) {
			terms := searchTermsOf(tt.search)
			got, changed := correctThaiSearch(terms, names)
			want := tt.want
			if want == "" {
				want = tt.search
			}
			if text := strings.Join(got, " "); text != want || changed != (tt.want != "") {
				t.Fatalf("%q became %q (changed %v), want %q", tt.search, text, changed, want)
			}
		})
	}
}

func TestThaiSearchTakesTheCorrectionMostNamesShare(t *testing.T) {
	names := thaiNames("เสือดาว", "เสื้อขาว", "เสื้อดำ", "เสื้อแดง")
	if got, _ := correctThaiSearch([]string{"เสิ้อ"}, names); got[0] != "เสื้อ" {
		t.Fatalf("got %v", got)
	}
}

func TestThaiCutsKeepVowelsWithTheirConsonant(t *testing.T) {
	text := newThaiText("เสื้อดำ Nike")
	var words []string
	start := 0
	for i := 1; i < len(text.cuts); i++ {
		if text.cuts[i] {
			words = append(words, string(text.letters[start:i]))
			start = i
		}
	}
	if got := strings.Join(words, "|"); got != "เสื้|อ|ดำ| |nike" {
		t.Fatalf("cuts = %s", got)
	}
}

// The whole catalog is compared for a search without results, so this has to
// stay in the range of milliseconds for the 5,000 names that are kept.
func BenchmarkCorrectThaiSearch(b *testing.B) {
	things := []string{"เสื้อยืด", "กางเกงขาสั้น", "กระเป๋าสะพาย", "รองเท้าวิ่ง", "โคมไฟตั้งโต๊ะ", "หม้อหุงข้าว", "ผ้าปูที่นอน"}
	kinds := []string{"ผ้าฝ้าย", "หนังแท้", "ไม้ไผ่", "ทองเหลือง", "กันน้ำ", "ลายดอก"}
	colors := []string{"สีขาว", "สีดำ", "สีแดง", "สีฟ้า", "สีเขียว"}
	names := make([]thaiText, 5000)
	for i := range names {
		names[i] = newThaiText(fmt.Sprintf("%s%s %s รุ่น %d\nแฟชั่น",
			things[i%len(things)], kinds[i%len(kinds)], colors[i%len(colors)], i))
	}
	for _, search := range []string{"กระเปาสะพาย", "สีแดงเสื้อยึดผ้าฝ้าย", "ตู้เย็นสองประตูประหยัดไฟ"} {
		b.Run(search, func(b *testing.B) {
			for b.Loop() {
				correctThaiSearch([]string{search}, names)
			}
		})
	}
}

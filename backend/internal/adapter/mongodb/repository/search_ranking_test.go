package repository

import (
	"reflect"
	"testing"
)

func TestEditDistance(t *testing.T) {
	for _, tt := range []struct {
		a, b string
		want int
	}{
		{"lamp", "lamp", 0},
		{"lmap", "lamp", 1}, // neighbouring swap
		{"lamb", "lamp", 1}, // substitution
		{"lam", "lamp", 1},  // insertion
		{"headphnes", "headphones", 1},
		{"kettel", "kettle", 1}, // swap at the end
		{"chair", "lamp", 4},
		{"เสื้อ", "เสือ", 1},
	} {
		if got := editDistance(tt.a, tt.b); got != tt.want {
			t.Errorf("editDistance(%q, %q) = %d, want %d", tt.a, tt.b, got, tt.want)
		}
	}
}

func TestCorrectSearch(t *testing.T) {
	vocabulary := map[string]int{"lamp": 3, "lame": 1, "headphones": 2, "kettle": 1, "desk": 2}
	for _, tt := range []struct {
		name    string
		terms   []string
		want    []string
		changed bool
	}{
		{"known words stay", []string{"Lamp", "desk"}, []string{"Lamp", "desk"}, false},
		{"one edit, the common word wins a tie", []string{"lamq"}, []string{"lamp"}, true},
		{"long words allow two edits", []string{"hedphnes"}, []string{"headphones"}, true},
		{"short words are left alone", []string{"lmp"}, []string{"lmp"}, false},
		{"too far stays", []string{"chairs"}, []string{"chairs"}, false},
		{"Thai is left alone", []string{"โคมไฟ"}, []string{"โคมไฟ"}, false},
		{"only the misspelled term changes", []string{"desk", "kettel"}, []string{"desk", "kettle"}, true},
	} {
		t.Run(tt.name, func(t *testing.T) {
			got, changed := correctSearch(tt.terms, vocabulary)
			if !reflect.DeepEqual(got, tt.want) || changed != tt.changed {
				t.Fatalf("correctSearch(%v) = %v, %v; want %v, %v", tt.terms, got, changed, tt.want, tt.changed)
			}
		})
	}
}

func TestSearchVocabularyWords(t *testing.T) {
	got := searchVocabularyWords("Brass Desk-Lamp (2 pcs)", "โคมไฟ Home")
	want := []string{"brass", "desk", "lamp", "pcs", "home"}
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("words = %v, want %v", got, want)
	}
}

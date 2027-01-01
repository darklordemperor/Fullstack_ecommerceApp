package model

import (
	"reflect"
	"strings"
	"testing"
)

func TestCleanSpecifications(t *testing.T) {
	got, ok := CleanSpecifications([]ProductSpecification{{" วัสดุ ", " ผ้าฝ้าย "}, {"Weight", "200 g"}})
	if !ok || !reflect.DeepEqual(got, []ProductSpecification{{"วัสดุ", "ผ้าฝ้าย"}, {"Weight", "200 g"}}) {
		t.Fatalf("clean = %+v, %v", got, ok)
	}
	for name, bad := range map[string][]ProductSpecification{
		"no name":    {{" ", "Cotton"}},
		"no value":   {{"Material", ""}},
		"twice":      {{"Weight", "1"}, {"weight ", "2"}},
		"long name":  {{strings.Repeat("ก", 41), "x"}},
		"long value": {{"x", strings.Repeat("ก", 121)}},
		"too many":   make([]ProductSpecification, 21),
	} {
		if _, ok := CleanSpecifications(bad); ok {
			t.Errorf("%s was accepted", name)
		}
	}
}

func TestCleanSizeTable(t *testing.T) {
	got, ok := SizeTable{Columns: []string{" Size", "Chest (cm)"}, Rows: [][]string{{"S ", "90"}, {"M", ""}}}.Clean()
	want := &SizeTable{Columns: []string{"Size", "Chest (cm)"}, Rows: [][]string{{"S", "90"}, {"M", ""}}}
	if !ok || !reflect.DeepEqual(got, want) {
		t.Fatalf("clean = %+v, %v", got, ok)
	}
	if none, ok := (SizeTable{}).Clean(); !ok || none != nil {
		t.Fatalf("an empty table = %+v, %v", none, ok)
	}
	for name, bad := range map[string]SizeTable{
		"one column":    {[]string{"Size"}, [][]string{{"S"}}},
		"no rows":       {[]string{"Size", "Chest"}, nil},
		"no titles":     {nil, [][]string{{"S", "90"}}},
		"untitled":      {[]string{"Size", " "}, [][]string{{"S", "90"}}},
		"short row":     {[]string{"Size", "Chest"}, [][]string{{"S"}}},
		"nameless size": {[]string{"Size", "Chest"}, [][]string{{" ", "90"}}},
		"long cell":     {[]string{"Size", "Chest"}, [][]string{{"S", strings.Repeat("9", 31)}}},
		"too many rows": {[]string{"Size", "Chest"}, make([][]string, 31)},
	} {
		if _, ok := bad.Clean(); ok {
			t.Errorf("%s was accepted", name)
		}
	}
}

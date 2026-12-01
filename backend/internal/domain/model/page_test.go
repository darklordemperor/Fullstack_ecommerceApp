package model

import "testing"

func TestNewPageRequestClamps(t *testing.T) {
	cases := []struct {
		page, limit         int
		wantPage, wantLimit int
	}{
		{0, 0, 1, DefaultListLimit},
		{-3, -1, 1, DefaultListLimit},
		{2, 25, 2, 25},
		{1, 5000, 1, MaxListLimit},
	}
	for _, tc := range cases {
		got := NewPageRequest(tc.page, tc.limit)
		if got.Page != tc.wantPage || got.Limit != tc.wantLimit {
			t.Fatalf("NewPageRequest(%d,%d) = %+v", tc.page, tc.limit, got)
		}
	}
	if skip := NewPageRequest(3, 20).Skip(); skip != 40 {
		t.Fatalf("skip = %d, want 40", skip)
	}
}

func TestNewPageMeta(t *testing.T) {
	meta := NewPageMeta(NewPageRequest(2, 20), 41)
	if meta.TotalPages != 3 || !meta.HasNext || !meta.HasPrevious || meta.Total != 41 {
		t.Fatalf("meta = %+v", meta)
	}
	empty := NewPageMeta(NewPageRequest(1, 20), 0)
	if empty.TotalPages != 0 || empty.HasNext || empty.HasPrevious {
		t.Fatalf("empty meta = %+v", empty)
	}
}

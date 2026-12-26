package repository

import (
	"cmp"
	"math"
	"math/bits"
	"slices"
	"strings"
	"unicode"

	"ecommerce/backend/internal/domain/model"
)

// Thai is written without spaces, so a search has no words to look up or to
// correct. Instead of a dictionary, the names in the catalog say what the
// words are: a search that found nothing is laid over each name, letter by
// letter. A jump to another place in the name splits the search there
// ("เสื้อผ้าฝ้ายสีขาว" fits "เสื้อสีขาว ผ้าฝ้าย"), and a few letters may differ.
// The name that needs the least of both gives the corrected search; of two
// that need the same, the one with fewer different letters.
const (
	thaiStepCost = 1
	thaiMaxJumps = 3
	// thaiMinPiece keeps a search from being cut into letters that fit
	// anything.
	thaiMinPiece = 3
	thaiNoFit    = math.MaxInt32 / 2
)

// thaiText is a product's name and category in lower case, with the places
// where a word may start or end.
type thaiText struct {
	letters []rune
	cuts    []bool
	// separators and marks say which letters are none, and which are vowels
	// or tone marks above or below another.
	separators, marks []bool
	// used has a bit for each of the 128 characters of the Thai block.
	used [2]uint64
}

func newThaiText(text string) thaiText {
	letters := []rune(strings.ToLower(text))
	result := thaiText{
		letters: letters, cuts: thaiCuts(letters),
		separators: make([]bool, len(letters)), marks: make([]bool, len(letters)),
	}
	for i, letter := range letters {
		result.separators[i], result.marks[i] = isSeparator(letter), unicode.Is(unicode.Mn, letter)
		if at := letter - 0x0E00; at >= 0 && at < 128 {
			result.used[at/64] |= 1 << (at % 64)
		}
	}
	return result
}

// thaiCuts says for each position whether a word can start or end there: not
// between a consonant and its vowel or tone mark, nor inside a Latin word.
func thaiCuts(letters []rune) []bool {
	cuts := make([]bool, len(letters)+1)
	cuts[0], cuts[len(letters)] = true, true
	for i := 1; i < len(letters); i++ {
		before, after := letters[i-1], letters[i]
		switch {
		case isSeparator(before) || isSeparator(after):
			cuts[i] = true
		case !isThai(before) && !isThai(after):
		case strings.ContainsRune("เแโใไ", before) && isThai(after):
		case unicode.Is(unicode.Mn, after) || strings.ContainsRune("ะาำๅๆฯ", after):
		case i+1 < len(letters) && letters[i+1] == '์':
		default:
			cuts[i] = true
		}
	}
	return cuts
}

func isSeparator(r rune) bool {
	return !unicode.IsLetter(r) && !unicode.IsDigit(r) && !unicode.Is(unicode.Mn, r)
}

// thaiMaxEdits is how many letters of a search may differ.
func thaiMaxEdits(length int) int {
	switch {
	case length < 4:
		return 0
	case length < 10:
		return 1
	default:
		return 2
	}
}

// correctThaiSearch replaces the Thai terms by what fits one of the names
// best; of equally good corrections the one most names agree on wins. It
// reports whether anything changed.
func correctThaiSearch(terms []string, names []thaiText) ([]string, bool) {
	var searches []thaiText
	for _, term := range terms {
		if strings.ContainsFunc(term, isThai) {
			searches = append(searches, newThaiText(term))
		}
	}
	if len(searches) == 0 {
		return terms, false
	}
	var fitter thaiFitter
	best, votes := thaiFit{cost: thaiNoFit}, map[string]int{}
	for _, name := range names {
		var total thaiFit
		for _, search := range searches {
			fit, ok := fitter.fit(search, name, best.cost-total.cost)
			if !ok {
				total.cost = thaiNoFit
				break
			}
			total.cost, total.edits = total.cost+fit.cost, total.edits+fit.edits
			total.text += fit.text + "\n"
		}
		order := cmp.Or(cmp.Compare(total.cost, best.cost), cmp.Compare(total.edits, best.edits))
		if total.cost >= thaiNoFit || order > 0 {
			continue
		}
		if order < 0 {
			best = total
			clear(votes)
		}
		votes[total.text]++
	}
	if len(votes) == 0 {
		return terms, false
	}
	winner := ""
	for candidate, count := range votes {
		if winner == "" || count > votes[winner] || (count == votes[winner] && candidate < winner) {
			winner = candidate
		}
	}
	fitted := strings.Split(winner, "\n")
	corrected, changed := make([]string, 0, len(terms)), false
	for _, term := range terms {
		if strings.ContainsFunc(term, isThai) && fitted[0] != strings.ToLower(term) {
			term, changed = fitted[0], true
		}
		if strings.ContainsFunc(term, isThai) {
			fitted = fitted[1:]
		}
		corrected = append(corrected, strings.Fields(term)...)
	}
	if !changed || len(corrected) > model.MaxListSearchTerms {
		return terms, false
	}
	return corrected, true
}

// thaiFit is a search as a name has it, what that costs, and how many letters
// differ.
type thaiFit struct {
	cost, edits int
	text        string
}

type thaiStep uint8

const (
	thaiStart  thaiStep = iota
	thaiLetter          // the same letter in both, or one typed for another (never a mark for a consonant)
	thaiExtra           // a letter only the search has
	thaiMissed          // a letter only the name has
	thaiSwap            // two neighbouring letters the wrong way round
	thaiJump            // on to another place in the name
)

// thaiFitter lays searches over names; it reuses its tables between them.
type thaiFitter struct {
	costs []int32
	steps []thaiStep
	jumps []int
}

// fit returns the cheapest way to read search in name. It reports false when
// that costs more than limit or breaks the rules for typos and pieces.
func (f *thaiFitter) fit(search, name thaiText, limit int) (thaiFit, bool) {
	typed, letters := search.letters, name.letters
	rows, columns := len(typed)+1, len(letters)+1
	maxEdits := thaiMaxEdits(len(typed))
	if bits.OnesCount64(search.used[0]&^name.used[0])+bits.OnesCount64(search.used[1]&^name.used[1]) > maxEdits {
		return thaiFit{}, false // Too many letters the name does not have at all.
	}
	limit = min(limit, (maxEdits+thaiMaxJumps)*thaiStepCost)
	if limit < 0 {
		return thaiFit{}, false
	}
	f.costs = slices.Grow(f.costs[:0], rows*columns)[:rows*columns]
	f.steps = slices.Grow(f.steps[:0], rows*columns)[:rows*columns]
	f.jumps = slices.Grow(f.jumps[:0], rows)[:rows]
	for k := range columns {
		f.costs[k], f.steps[k] = thaiNoFit, thaiStart
		if name.cuts[k] {
			f.costs[k] = 0
		}
	}
	cheapestBefore := 0
	for i := 1; i < rows; i++ {
		cheapest := f.fillRow(search, name, i)
		if min(cheapest, cheapestBefore) > limit {
			return thaiFit{}, false
		}
		cheapestBefore = cheapest
	}
	end, cost := 0, int32(thaiNoFit)
	for k := range columns {
		if name.cuts[k] && f.costs[(rows-1)*columns+k] < cost {
			end, cost = k, f.costs[(rows-1)*columns+k]
		}
	}
	if int(cost) > limit {
		return thaiFit{}, false
	}
	text, edits := f.pieces(len(typed), end, letters)
	return thaiFit{cost: int(cost), edits: edits, text: text}, text != "" && edits <= maxEdits
}

// fillRow works out what it costs to have read the first i letters when
// standing at each place in the name, and returns the lowest.
func (f *thaiFitter) fillRow(search, name thaiText, i int) int {
	typed, letters, columns := search.letters, name.letters, len(name.letters)+1
	row, above := f.costs[i*columns:(i+1)*columns], f.costs[(i-1)*columns:i*columns]
	steps := f.steps[i*columns : (i+1)*columns]
	letter, cheapest, cheapestCut := typed[i-1], int32(thaiNoFit), int32(thaiNoFit)
	mark, separators, marks := search.marks[i-1], name.separators[:len(letters)], name.marks[:len(letters)]
	for k := range columns {
		cost, step := above[k]+thaiStepCost, thaiExtra
		if k > 0 {
			at := letters[k-1]
			separator := separators[k-1]
			if at == letter {
				if above[k-1] <= cost {
					cost, step = above[k-1], thaiLetter
				}
			} else if !separator && marks[k-1] == mark && above[k-1]+thaiStepCost <= cost {
				cost, step = above[k-1]+thaiStepCost, thaiLetter
			}
			skip := int32(thaiStepCost)
			if separator {
				skip = 0
				if !search.cuts[i] {
					skip = thaiNoFit
				}
			}
			if row[k-1]+skip < cost {
				cost, step = row[k-1]+skip, thaiMissed
			}
			if i > 1 && k > 1 && at != letter && letter == letters[k-2] && typed[i-2] == at {
				if swapped := f.costs[(i-2)*columns+k-2] + thaiStepCost; swapped < cost {
					cost, step = swapped, thaiSwap
				}
			}
		}
		row[k], steps[k] = min(cost, thaiNoFit), step
		cheapest = min(cheapest, cost)
		if name.cuts[k] && cost < cheapestCut {
			cheapestCut, f.jumps[i] = cost, k
		}
	}
	if search.cuts[i] && i < len(typed) {
		for k := range columns {
			if name.cuts[k] && cheapestCut+thaiStepCost < row[k] {
				row[k], steps[k] = cheapestCut+thaiStepCost, thaiJump
			}
		}
	}
	return int(cheapest)
}

// pieces walks back from the end and collects the parts of the name in the
// order of the search, with the number of letters that differ. It returns
// nothing when a part is too short.
func (f *thaiFitter) pieces(i, k int, letters []rune) (string, int) {
	columns := len(letters) + 1
	pieceEnd, typedEnd, edits := k, i, 0
	var parts []string
	for {
		step := f.steps[i*columns+k]
		if step == thaiStart || step == thaiJump {
			if len(parts) > 0 || step == thaiJump {
				if typedEnd-i < thaiMinPiece {
					return "", 0
				}
			}
			words := strings.FieldsFunc(string(letters[k:pieceEnd]), isSeparator)
			parts = append(parts, strings.Join(words, " "))
			if step == thaiStart {
				break
			}
			k = f.jumps[i]
			pieceEnd, typedEnd = k, i
			step = f.steps[i*columns+k]
		}
		cost := f.costs[i*columns+k]
		switch step {
		case thaiExtra:
			i--
		case thaiMissed:
			k--
		case thaiSwap:
			i, k = i-2, k-2
		default:
			i, k = i-1, k-1
		}
		if f.costs[i*columns+k] < cost {
			edits++
		}
	}
	slices.Reverse(parts)
	return strings.Join(parts, " "), edits
}

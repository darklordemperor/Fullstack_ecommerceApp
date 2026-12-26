package api_test

import (
	"os"
	"strings"
	"testing"

	"go.yaml.in/yaml/v3"
)

// Nothing else reads the API description, so a slip while editing it would go
// unnoticed: it must parse, every reference must lead somewhere and an
// operation's id must name one operation.
func TestOpenAPIDescriptionIsConsistent(t *testing.T) {
	raw, err := os.ReadFile("openapi.yaml")
	if err != nil {
		t.Fatal(err)
	}
	var document map[string]any
	if err := yaml.Unmarshal(raw, &document); err != nil {
		t.Fatal(err)
	}
	operations := map[string]bool{}
	var walk func(node any)
	walk = func(node any) {
		switch value := node.(type) {
		case map[string]any:
			if reference, ok := value["$ref"].(string); ok && !resolves(document, reference) {
				t.Errorf("%s leads nowhere", reference)
			}
			if id, ok := value["operationId"].(string); ok {
				if operations[id] {
					t.Errorf("operationId %s is used twice", id)
				}
				operations[id] = true
			}
			for _, child := range value {
				walk(child)
			}
		case []any:
			for _, child := range value {
				walk(child)
			}
		}
	}
	walk(document)
}

func resolves(document map[string]any, reference string) bool {
	var node any = document
	for name := range strings.SplitSeq(strings.TrimPrefix(reference, "#/"), "/") {
		parent, ok := node.(map[string]any)
		if !ok {
			return false
		}
		if node, ok = parent[name]; !ok {
			return false
		}
	}
	return true
}

package architecture_test

import (
	"go/parser"
	"go/token"
	"io/fs"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
)

const modulePrefix = "ecommerce/backend/"

func TestPackagesDependInward(t *testing.T) {
	t.Parallel()

	root := projectRoot(t)
	violations := []string{}
	err := filepath.WalkDir(root, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		if entry.IsDir() || !strings.HasSuffix(path, ".go") || strings.HasSuffix(path, "_test.go") {
			return nil
		}

		relative, err := filepath.Rel(root, path)
		if err != nil {
			return err
		}
		relative = filepath.ToSlash(relative)
		for _, imported := range importsForFile(t, path) {
			if violation := dependencyViolation(relative, imported); violation != "" {
				violations = append(violations, violation)
			}
		}
		return nil
	})
	if err != nil {
		t.Fatalf("walk backend source: %v", err)
	}
	if len(violations) > 0 {
		t.Fatalf("clean architecture dependency violations:\n%s", strings.Join(violations, "\n"))
	}
}

func TestDomainModelsHaveNoBSONTags(t *testing.T) {
	t.Parallel()

	root := filepath.Join(projectRoot(t), "internal", "domain", "model")
	err := filepath.WalkDir(root, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		if entry.IsDir() || !strings.HasSuffix(path, ".go") {
			return nil
		}
		content, err := os.ReadFile(path)
		if err != nil {
			return err
		}
		if strings.Contains(string(content), `bson:"`) {
			t.Errorf("domain model contains persistence tag: %s", path)
		}
		return nil
	})
	if err != nil {
		t.Fatalf("inspect domain model tags: %v", err)
	}
}

func TestLegacyRootPackagesDoNotReturn(t *testing.T) {
	t.Parallel()

	root := projectRoot(t)
	legacy := []string{
		"internal/config",
		"internal/db",
		"internal/handler",
		"internal/httpx",
		"internal/metrics",
		"internal/middleware",
		"internal/model",
		"internal/observability",
		"internal/payment",
		"internal/repository",
		"internal/usecase",
	}
	for _, relative := range legacy {
		path := filepath.Join(root, filepath.FromSlash(relative))
		if _, err := os.Stat(path); err == nil {
			t.Errorf("legacy package directory returned: %s", relative)
		} else if !os.IsNotExist(err) {
			t.Fatalf("inspect %s: %v", relative, err)
		}
	}
}

func projectRoot(t *testing.T) string {
	t.Helper()
	_, file, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("resolve architecture test path")
	}
	return filepath.Clean(filepath.Join(filepath.Dir(file), "..", ".."))
}

func importsForFile(t *testing.T, path string) []string {
	t.Helper()
	parsed, err := parser.ParseFile(token.NewFileSet(), path, nil, parser.ImportsOnly)
	if err != nil {
		t.Fatalf("parse %s: %v", path, err)
	}
	imports := make([]string, 0, len(parsed.Imports))
	for _, spec := range parsed.Imports {
		imports = append(imports, strings.Trim(spec.Path.Value, `"`))
	}
	return imports
}

func dependencyViolation(file, imported string) string {
	if (strings.HasPrefix(file, "internal/domain/") ||
		strings.HasPrefix(file, "internal/application/")) &&
		strings.HasPrefix(imported, "go.mongodb.org/") {
		return file + " imports MongoDB infrastructure dependency " + imported
	}

	if !strings.HasPrefix(imported, modulePrefix+"internal/") {
		return ""
	}

	forbidden := []string{}
	switch {
	case strings.HasPrefix(file, "internal/domain/"):
		forbidden = []string{"internal/adapter/", "internal/app/", "internal/application/", "internal/platform/"}
	case strings.HasPrefix(file, "internal/application/"):
		forbidden = []string{"internal/adapter/", "internal/app/", "internal/platform/"}
	case strings.HasPrefix(file, "internal/adapter/"):
		forbidden = []string{"internal/app/"}
	case strings.HasPrefix(file, "internal/platform/"):
		forbidden = []string{"internal/adapter/", "internal/app/", "internal/application/"}
	case strings.HasPrefix(file, "cmd/api/"):
		if imported != modulePrefix+"internal/app" {
			return file + " imports " + imported + "; cmd/api may import only internal/app"
		}
		return ""
	default:
		return ""
	}

	for _, prefix := range forbidden {
		if strings.HasPrefix(imported, modulePrefix+prefix) {
			return file + " imports forbidden dependency " + imported
		}
	}
	return ""
}

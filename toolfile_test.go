package toolfile

import (
	"encoding/json"
	"os"
	"path/filepath"
	"reflect"
	"testing"
)

func TestCases(t *testing.T) {
	text, err := os.ReadFile("tests/cases.json")
	if err != nil {
		t.Fatal(err)
	}
	var cases []struct {
		Name     string            `json:"name"`
		Files    map[string]string `json:"files"`
		Dir      string            `json:"dir"`
		Expected any               `json:"expected"`
		Error    bool              `json:"error"`
	}
	if err := json.Unmarshal(text, &cases); err != nil {
		t.Fatal(err)
	}
	for _, each := range cases {
		t.Run(each.Name, func(t *testing.T) {
			root := t.TempDir()
			for name, text := range each.Files {
				path := filepath.Join(root, name)
				if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
					t.Fatal(err)
				}
				if err := os.WriteFile(path, []byte(text), 0o644); err != nil {
					t.Fatal(err)
				}
			}
			dir := filepath.Join(root, each.Dir)
			for _, path := range []string{filepath.Join(root, "home"), dir} {
				if err := os.MkdirAll(path, 0o755); err != nil {
					t.Fatal(err)
				}
			}
			got, err := load(dir, filepath.Join(root, "home"))
			if each.Error {
				if err == nil {
					t.Fatalf("expected an error, read %v", got)
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			encoded, _ := json.Marshal(got)
			var read any
			_ = json.Unmarshal(encoded, &read)
			if !reflect.DeepEqual(read, each.Expected) {
				t.Fatalf("read %s", encoded)
			}
		})
	}
}

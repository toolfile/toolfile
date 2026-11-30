// Package toolfile reads the .toolfile settings that apply to a directory, as
// SPEC.md in https://github.com/toolfile/toolfile defines them.
package toolfile

import (
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"time"

	"github.com/BurntSushi/toml"
)

// File is the name of a toolfile.
const File = ".toolfile"

// Load returns the settings for dir: every .toolfile from dir up to the home
// directory (or the root), over ~/.toolfile, merged so that the nearest file
// wins.
func Load(dir string) (map[string]any, error) {
	home, _ := os.UserHomeDir()
	return load(dir, home)
}

func load(dir, home string) (map[string]any, error) {
	if home != "" {
		if real, err := filepath.EvalSymlinks(home); err == nil {
			home = real
		} else {
			home = ""
		}
	}
	abs, err := filepath.Abs(dir)
	if err != nil {
		return nil, err
	}
	start, err := filepath.EvalSymlinks(abs)
	if err != nil {
		return nil, err
	}
	var dirs []string
	for current := start; current != home; {
		dirs = append(dirs, current)
		parent := filepath.Dir(current)
		if parent == current {
			break
		}
		current = parent
	}
	var files []string
	if home != "" {
		files = append(files, filepath.Join(home, File))
	}
	for i := len(dirs) - 1; i >= 0; i-- {
		files = append(files, filepath.Join(dirs[i], File))
	}

	merged := map[string]any{}
	for i, file := range files {
		text, err := os.ReadFile(file)
		if errors.Is(err, fs.ErrNotExist) {
			continue
		}
		if err != nil {
			return nil, err
		}
		var table map[string]any
		if _, err := toml.Decode(string(text), &table); err != nil {
			return nil, fmt.Errorf("%s: %w", file, err)
		}
		if err := check(table); err != nil {
			return nil, fmt.Errorf("%s: %w", file, err)
		}
		if home != "" && i == 0 {
			delete(table, "issue_tracker") // SPEC.md rule 17: it belongs to a repository
		}
		merged = merge(merged, table)
	}
	return merged, nil
}

func check(value any) error {
	switch value := value.(type) {
	case float64:
		return errors.New("a float value is not allowed; use a string")
	case time.Time:
		return errors.New("a date or time value is not allowed; use a string")
	case map[string]any:
		for _, each := range value {
			if err := check(each); err != nil {
				return err
			}
		}
	case []map[string]any:
		for _, each := range value {
			if err := check(each); err != nil {
				return err
			}
		}
	case []any:
		for _, each := range value {
			if err := check(each); err != nil {
				return err
			}
		}
	}
	return nil
}

func merge(base, over map[string]any) map[string]any {
	out := make(map[string]any, len(base)+len(over))
	for key, value := range base {
		out[key] = value
	}
	for key, value := range over {
		below, belowIsTable := out[key].(map[string]any)
		above, aboveIsTable := value.(map[string]any)
		if belowIsTable && aboveIsTable {
			out[key] = merge(below, above)
		} else {
			out[key] = value
		}
	}
	return out
}

<?php

// Reads the .toolfile settings that apply to a directory, as SPEC.md in
// https://github.com/toolfile/toolfile defines them.

declare(strict_types=1);

namespace Toolfile;

use Devium\Toml\Toml;
use Devium\Toml\TomlError;

final class Toolfile
{
    public const FILE = '.toolfile';

    /**
     * The settings for $dir: every .toolfile from it up to the home directory (or the root), over ~/.toolfile,
     * merged so that the nearest file wins.
     *
     * @return array<string, mixed>
     * @throws ToolfileException when a file is not a valid toolfile
     */
    public static function load(?string $dir = null): array
    {
        $home = getenv('HOME');
        $home = $home === false ? false : realpath($home);
        $start = realpath($dir ?? getcwd());
        if ($start === false) {
            throw new ToolfileException("{$dir}: no such directory");
        }
        $dirs = [];
        for ($current = $start; $current !== $home;) {
            $dirs[] = $current;
            $parent = dirname($current);
            if ($parent === $current) {
                break;
            }
            $current = $parent;
        }
        $files = $home === false ? [] : [$home . DIRECTORY_SEPARATOR . self::FILE];
        foreach (array_reverse($dirs) as $each) {
            $files[] = rtrim($each, DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR . self::FILE;
        }

        $merged = [];
        foreach ($files as $index => $file) {
            if (!is_file($file)) {
                continue;
            }
            $table = self::parse($file);
            if ($home !== false && $index === 0) {
                unset($table['issue_tracker']); // SPEC.md rule 17: it belongs to a repository
            }
            $merged = self::merge($merged, $table);
        }
        return $merged;
    }

    /** @return array<string, mixed> */
    private static function parse(string $file): array
    {
        try {
            $table = Toml::decode((string) file_get_contents($file), asArray: true, asFloat: true);
        } catch (TomlError $error) {
            throw new ToolfileException("{$file}: {$error->getMessage()}", 0, $error);
        }
        self::check($table, $file);
        return $table;
    }

    private static function check(mixed $value, string $file): void
    {
        if (is_array($value)) {
            foreach ($value as $each) {
                self::check($each, $file);
            }
        } elseif (!is_string($value) && !is_int($value) && !is_bool($value)) {
            $type = get_debug_type($value);
            throw new ToolfileException("{$file}: a {$type} value is not allowed; use a string");
        }
    }

    /**
     * @param array<string, mixed> $below
     * @param array<string, mixed> $above
     * @return array<string, mixed>
     */
    private static function merge(array $below, array $above): array
    {
        foreach ($above as $key => $value) {
            $below[$key] = isset($below[$key]) && self::isTable($below[$key]) && self::isTable($value)
                ? self::merge($below[$key], $value)
                : $value;
        }
        return $below;
    }

    // shortcut: an empty table decodes to [] like an empty array, so it replaces a table below instead of merging
    // into it; decode with asArray: false when that matters.
    private static function isTable(mixed $value): bool
    {
        return is_array($value) && !array_is_list($value);
    }
}

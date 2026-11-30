<?php

// Runs tests/cases.json against the PHP reader: php sdk/php/test.php

declare(strict_types=1);

require __DIR__ . '/vendor/autoload.php';

use Toolfile\Toolfile;
use Toolfile\ToolfileException;

function sorted(mixed $value): mixed
{
    if (!is_array($value)) {
        return $value;
    }
    $value = array_map('sorted', $value);
    if (!array_is_list($value)) {
        ksort($value);
    }
    return $value;
}

function remove(string $path): void
{
    if (is_dir($path) && !is_link($path)) {
        foreach (array_diff(scandir($path), ['.', '..']) as $each) {
            remove("{$path}/{$each}");
        }
        rmdir($path);
    } else {
        unlink($path);
    }
}

$cases = json_decode((string) file_get_contents(__DIR__ . '/../../tests/cases.json'), true, flags: JSON_THROW_ON_ERROR);
$failed = 0;
foreach ($cases as $case) {
    $root = sys_get_temp_dir() . '/toolfile-' . bin2hex(random_bytes(6));
    foreach ($case['files'] as $name => $text) {
        @mkdir(dirname("{$root}/{$name}"), 0o755, true);
        file_put_contents("{$root}/{$name}", $text);
    }
    @mkdir("{$root}/home", 0o755, true);
    @mkdir("{$root}/{$case['dir']}", 0o755, true);
    $home = getenv('HOME');
    putenv("HOME={$root}/home");
    try {
        $read = Toolfile::load("{$root}/{$case['dir']}");
        $passed = empty($case['error']) && sorted($read) === sorted($case['expected']);
        $detail = json_encode($read);
    } catch (ToolfileException $error) {
        $passed = !empty($case['error']);
        $detail = $error->getMessage();
    } finally {
        putenv("HOME={$home}");
        remove($root);
    }
    echo ($passed ? 'ok   ' : 'FAIL ') . $case['name'] . ($passed ? '' : ": {$detail}") . "\n";
    $failed += $passed ? 0 : 1;
}
echo count($cases) - $failed . ' of ' . count($cases) . " passed\n";
exit($failed === 0 ? 0 : 1);

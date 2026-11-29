"""Read the .toolfile settings that apply to a directory, as SPEC.md in
https://github.com/toolfile/toolfile defines them."""

import datetime
import os
import tomllib
from pathlib import Path

__all__ = ['FILE', 'load']

FILE = '.toolfile'


def load(directory=None):
    """The settings for `directory`: every .toolfile from it up to the home
    directory (or the root), over ~/.toolfile, merged so that the nearest file
    wins. Raises ValueError for a file that is not a valid toolfile."""
    home = _real(Path.home())
    dirs = []
    current = Path(directory or os.getcwd()).resolve(strict=True)
    while current != home:
        dirs.append(current)
        if current.parent == current:
            break
        current = current.parent
    files = ([home / FILE] if home else []) + [each / FILE for each in reversed(dirs)]

    merged = {}
    for file in files:
        try:
            with file.open('rb') as stream:
                data = tomllib.load(stream)
        except FileNotFoundError:
            continue
        except tomllib.TOMLDecodeError as error:
            raise ValueError(f'{file}: {error}') from error
        _check(data, file)
        if home and file == files[0] and 'issue_tracker' in data:
            raise ValueError(f'{file}: issue_tracker belongs to a repository, not to the user file')
        merged = _merge(merged, data)
    return merged


def _real(path):
    try:
        return path.resolve(strict=True)
    except OSError:
        return None


def _check(value, file):
    if isinstance(value, dict):
        for each in value.values():
            _check(each, file)
    elif isinstance(value, list):
        for each in value:
            _check(each, file)
    elif isinstance(value, (float, datetime.date, datetime.time)):
        raise ValueError(f'{file}: a {type(value).__name__} value is not allowed; use a string')


def _merge(base, over):
    out = dict(base)
    for key, value in over.items():
        below = out.get(key)
        out[key] = _merge(below, value) if isinstance(below, dict) and isinstance(value, dict) else value
    return out

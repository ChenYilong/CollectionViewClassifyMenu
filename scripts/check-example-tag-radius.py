#!/usr/bin/env python3
"""Fails when a React Native or Flutter example overrides the tag list's corner radius.

The tag list's own default is the capsule, and an example switches to Liquid Glass with the style parameter alone
(docs/tag-liquid-glass.md, acceptance of the capsule rule). 0 means square corners.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCES = (
    ('react-native/react-native-cyl-tag-list/example/src', ('*.ts', '*.tsx')),
    ('flutter/cyl_collection_view_classify_menu/example/lib', ('*.dart',)),
)
# The tag radius only: sectionCornerRadius and headerCornerRadius are other settings.
OVERRIDE = re.compile(r"\bcornerRadius\b")


def main() -> int:
    found, checked = [], 0
    for folder, patterns in SOURCES:
        files = sorted(path for pattern in patterns for path in (ROOT / folder).rglob(pattern))
        if not files:
            found.append(f'{folder}: no source file found')
        for path in files:
            checked += 1
            for number, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
                if OVERRIDE.search(line):
                    found.append(f'{path.relative_to(ROOT).as_posix()}:{number}: {line.strip()}')
    if found:
        print('Example tag lists must keep the library default (capsule) radius:')
        print('\n'.join(found))
        return 1
    print(f'OK: {checked} example sources keep the default tag radius.')
    return 0


if __name__ == '__main__':
    sys.exit(main())

#!/usr/bin/env python3
"""Shrinks the example screenshots in place before they go to the image repository (docs/CI-CD.md).

Usage: python3 scripts/shrink-screenshots.py <folder>   (needs Pillow)

[EN] Every PNG under the folder is scaled down to at most WIDTH pixels wide (half of an iPhone screenshot, so text stays
     readable) and reduced to 256 colours. Prints the size before and after, per image and in total.
[CN] 把目录下每张 PNG 缩小到最宽 WIDTH 像素（iPhone 截图的一半，文字仍可读）并减为 256 色。输出每张与合计的前后大小。
"""
import sys
from pathlib import Path

from PIL import Image

WIDTH = 603


def shrink(path):
    with Image.open(path) as source:
        image = source.convert('RGB')
    if image.width > WIDTH:
        image = image.resize((WIDTH, round(image.height * WIDTH / image.width)), Image.LANCZOS)
    image.quantize(256, dither=Image.Dither.NONE).save(path, 'PNG', optimize=True)


def main():
    if len(sys.argv) != 2:
        sys.exit('usage: shrink-screenshots.py <folder>')
    files = sorted(Path(sys.argv[1]).rglob('*.png'))
    if not files:
        sys.exit(f'No PNG under {sys.argv[1]}')
    total_before = total_after = 0
    print('| Image | Before (bytes) | After (bytes) |')
    print('| --- | ---: | ---: |')
    for path in files:
        before = path.stat().st_size
        shrink(path)
        after = path.stat().st_size
        total_before += before
        total_after += after
        print(f'| {path.name} | {before} | {after} |')
    print(f'| **Total ({len(files)})** | {total_before} | {total_after} |')


if __name__ == '__main__':
    main()

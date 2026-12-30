"""Post-render step for fluid type: note each image's usual width as --w.

Maps and illustrations have a fixed width in pixels (width="235"). On large
screens styles.css scales them with the text, and to do that it needs the
number as a CSS variable: style="--w:235". The width attribute stays, so
smaller screens and older browsers are unaffected.
"""
import os
import pathlib
import re

OUT = pathlib.Path(os.environ.get("QUARTO_PROJECT_OUTPUT_DIR", "_book"))
IMG = re.compile(r'<img\b(?![^>]*\bstyle=)([^>]*?)\bwidth="(\d+(?:\.\d+)?)"')

count = 0
for page in OUT.rglob("*.html"):
    html = page.read_text(encoding="utf-8")
    new, n = IMG.subn(r'<img\1width="\2" style="--w:\2"', html)
    if n:
        page.write_text(new, encoding="utf-8")
        count += n
print(f"fluid-images: {count} images")

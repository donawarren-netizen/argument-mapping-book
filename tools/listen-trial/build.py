#!/usr/bin/env python3
"""Build the trial "Listen" page: a copy of the Preface as one HTML file.

    python3 tools/listen-trial/build.py <output.html>

Nothing in the book refers to this folder, so the trial can't be published
by accident. It renders a temporary copy of the project, Preface only.
"""
import pathlib, re, shutil, subprocess, sys, tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent

def main():
    out = pathlib.Path(sys.argv[1]).resolve()
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        for f in ("index.qmd", "styles.css", "search-label.html"):
            shutil.copy(ROOT / f, tmp / f)
        shutil.copytree(ROOT / "filters", tmp / "filters")
        (tmp / "tools").mkdir()
        shutil.copy(ROOT / "tools/fix-duplicate-ids.py", tmp / "tools")
        (tmp / "listen.html").write_text(
            "<style>\n" + (HERE / "listen.css").read_text(encoding="utf-8") + "</style>\n"
            "<script>\n" + (HERE / "listen.js").read_text(encoding="utf-8") + "</script>\n",
            encoding="utf-8")
        y = (ROOT / "_quarto.yml").read_text(encoding="utf-8")
        y = re.sub(r"    - index\.qmd\n.*?\nlang:", "    - index.qmd\n\nlang:", y, count=1, flags=re.S)
        for old, new in (
            ("  downloads: [docx]\n", ""),
            ("    include-after-body: search-label.html\n",
             "    include-after-body: [search-label.html, listen.html]\n    embed-resources: true\n"),
        ):
            assert old in y, old
            y = y.replace(old, new)
        (tmp / "_quarto.yml").write_text(y, encoding="utf-8")
        subprocess.run(["quarto", "render", "--to", "html"], cwd=tmp, check=True)
        shutil.copy(tmp / "_book/index.html", out)
    print("Trial page:", out)

if __name__ == "__main__":
    main()

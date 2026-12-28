#!/usr/bin/env python3
"""Build a trial "Drawn by the student" exercise as one HTML file.

    python3 tools/exercise-trial/build.py tools/exercise-trial/animal-welfare.json <out.html>

The drawing board is Simon Cullen's. His code isn't kept in this repository
until he gives permission; this script fetches it from his draft site. Nothing
in the book refers to this folder, so the trial can't be published by accident.
"""
import base64, html, json, pathlib, re, subprocess, sys

SITE = "https://live-maps-draft-7k3q.pages.dev"

def get(path):
    return subprocess.run(["curl", "-sSf", "-m", "30", "--retry", "3", SITE + path],
                          capture_output=True, check=True).stdout

def swap(text, old, new):
    assert text.count(old) == 1, f"Simon's code has changed: {text.count(old)} x {old!r}"
    return text.replace(old, new)

def main():
    ex = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
    css = "\n".join(get(f"/css/{n}.css").decode() for n in ("livemap", "site", "board"))
    css = re.sub(r"url\('?\"?(/fonts/[^'\")]+)'?\"?\)", lambda m: "url(data:font/woff2;base64,"
                 + base64.b64encode(get(m[1])).decode() + ")", css)
    js = get("/js/draw.js").decode()
    # Changes to our copy, to pass on to Simon:
    # 1. The button's spoken name includes its visible words (WCAG 2.5.3).
    js = swap(js, "`Put it at the top, in place of ", "`At the top instead: put it in place of ")
    # 2. Placement buttons are at least 24px on narrow screens (WCAG 2.5.8).
    js = swap(js, "thick:Math.round(e*1.3)+7", "thick:Math.max(24,Math.round(e*1.3)+7)")
    # 3. No "independent reasons" in the hint: that term arrives in Chapter 4.
    js = swap(js, "are independent reasons: each is supposed to support",
              "are under separate brackets, so each is supposed to support")
    task = json.dumps(ex["task"], ensure_ascii=False).replace("<", "\\u003c")
    title, steps = html.escape(ex["title"]), "".join(f"<li>{s}</li>" for s in ex["steps"])
    page = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title>{title} · Trial exercise</title>
<script>(d=>{{let t;try{{t=localStorage.getItem('dm-theme')}}catch{{}}d.dataset.theme=t||(matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light');d.classList.add('js')}})(document.documentElement)</script>
<style>
{css}
</style>
</head>
<body>
<a class="skip" href="#main">Skip to the content</a>
<header class="bar"><span class="home">Argument Mapping: trial exercise</span>
<button type="button" class="theme" aria-label="Switch between light and dark" style="margin-left:auto"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 14.5A8.5 8.5 0 0 1 9.5 4 8.5 8.5 0 1 0 20 14.5z"/></svg></button></header>
<main id="main" class="draw" tabindex="-1"><div class="task"><h1>{title}</h1><blockquote class="passage"><p>{html.escape(ex["passage"], quote=False)}</p></blockquote>
<ol class="parts" aria-label="Parts of this exercise">{steps}</ol><div id="part"></div></div>
<section class="bd-wrap" aria-label="Your map"></section></main>
<script type="application/json" id="task">{task}</script>
<script>document.querySelector('.theme').addEventListener('click',()=>{{const d=document.documentElement;d.dataset.theme=d.dataset.theme==='dark'?'light':'dark';try{{localStorage.setItem('dm-theme',d.dataset.theme)}}catch{{}}}})</script>
<script type="module">
{js}
</script>
</body>
</html>
"""
    pathlib.Path(sys.argv[2]).write_text(page, encoding="utf-8")
    print("Trial exercise:", sys.argv[2], len(page) // 1024, "KB")

if __name__ == "__main__":
    main()

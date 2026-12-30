# Notes for converting sections into this book

Owner: Dona (philosophy professor). She uploads one textbook section at a time,
all at once: the section's Word document, its .mup files and their PDFs (same
base name), and any other images (e.g. flattened illustrations).

## Structure
- One Quarto book. Each chapter is a `part:` in `_quarto.yml`; each section is its
  own .qmd file: `chapters/chNN/NN-SS-short-name.qmd`, title `# N.S Title`.
  Each chapter's introduction is N.0, so Example k is Section N.k (renumbered
  Dec 4 at Dona's request; notes before then use the old numbers, intro N.1).
  (Quarto drops part titles from Word, so the section number in the title is
  what identifies the chapter there.)
- Images in `images/chNN/`, outlines in `outlines/chNN/`. Use root-relative
  paths (`/images/...`, `{{< include /outlines/... >}}`).
- `number-sections: false`, `crossref: chapters: false` → figures are
  Figure 1, 2, 3 per section page. Dona only cross-references within a section.
- One book-wide Word file (`Argument-Mapping.docx`) is the student download.
- Word: map descriptions go in one "Appendix to Chapter N" after each chapter's
  last section (map-outline.lua finds chapters from the `# N.S` titles). Each map
  is labelled in bold ("Section 5.1, Figure 3"); its top claim is Heading 2, so
  maps get Heading 2–9. Word contents list shows Heading 1 only.
- Word: each chapter starts on a new page with its title from the `part:` entry
  (large, centered Heading 1; added by map-outline.lua). Part names must start
  "Chapter N:" for this to find them.
- Inserting a chapter or section between existing ones means renumbering
  everything after it: section titles, part names, figure ids, folder/file
  names, and any "Chapter N"/"Section N.S" mentions in the text — check with Dona.
- Word figure numbers restart at each section, matching the web: Quarto would
  number straight through the book, so filters/docx-figure-numbers.lua replaces
  Quarto's Word figures with its own captions and fixes `@fig-...` link text.

## Converting a section
- Convert the maps with the converter in `tools/MapConverter/` (the current
  version always lives here; Dona no longer uploads it):
  `pip install pypdfium2 pillow --break-system-packages`, then
  `python3 tools/MapConverter/convert_maps.py <folder of .mup+.pdf> <out>`.
  (`npm install docx` only if Dona wants the Word description files too.)
  Copy `<name>.png` to `images/chNN/` and `<name>_list.md` to `outlines/chNN/`.
  Save Dona's .mup and PDF (final versions, upload prefix removed) in
  `sources/chNN/`, committed with the section: they're the only backup of her
  maps (Dec 10). Chapters 1–4's .mup and PDF files were added Dec 11.
  Chapter 5's followed (Dec 11), so every
  chapter's maps are now backed up.
  The other outputs aren't used in the book; send them to Dona if she asks.
- Use the display width from the converter's `_quarto.md` (`width=NNNpx`) as the
  figure width, so map text is the same size across maps; take a starting point
  for `fig-alt` from it too, changing "Text description follows." to
  "A full text description is provided."
- Convert the .docx with pandoc to Markdown, then clean up: drop Word style
  classes on headings, move figures out of block quotes, remove Word image sizes.
  Delete empty bold lines (`** **`, `****`): invisible in Word, but `****` on its
  own line renders as a horizontal rule.
- Illustrations built from stacked image fragments in Word: use the flattened
  image files Dona supplies, with `fig-alt` and no caption (`.illustration`, px width).
- Callouts: Dona marks boxed text in her Word documents with plain-text markers,
  `[CALLOUT: Title]` ... `[END CALLOUT]`, optionally with a type and/or
  "collapsed" (`[CALLOUT tip: Title]`, `[CALLOUT, collapsed: Answer]`). Turn each
  into a Quarto callout (`::: {.callout-TYPE}` + `## Title`; default type note;
  `collapse="true"` if collapsed). If a document uses Word text boxes instead,
  convert them too and tell Dona what became of each. The first time callouts
  appear, check their colors with axe in light and dark mode.
- Argument maps: figure with caption + `#fig-` id + `fig-alt`, then a
  `::: {.map-outline fig="..."}` div including the map's `_list.md`.
  Only `_list.md` is used; `_quarto.md` (raw HTML) and `_description.docx` are not.
- Figure ids MUST start with the section number (`fig-5-1-full`): in Word all
  sections become one document, so ids must be unique book-wide.
- Match each map image to its outline by file name.
- Capital C when the text refers to a specific claim in an argument ("Claim 2",
  "Claims 2 and 3"), in body text, captions and alt text (Dona, Nov 4).
- Letters of missing (unstated) conclusions, ultimate or sub-, go in single
  quotes in body text, captions and alt text ("Claim 'a'", "the unstated
  subconclusion, 'a',"); missing premises don't (Dona, Dec 4).
- Flag (don't silently fix) wording differences between the text and the maps,
  and anything Claude invented (captions, alt text, titles).

## Conversion notes (`notes/`)
- `notes/textbook-platform-plan.md`: overall plan, decisions, and the notes for
  Chapters 1 and 2 (recovered Nov 22; frozen as of Nov 5 apart from "Later
  changes" at the end). From Chapter 3 on:
- One file per chapter (`notes/chapter-N-notes.md`), one entry per section,
  headed `## N.S Title (date)`, added in the same commit as the section. Follow
  the existing entries: passage and topics; maps (figure counts, .mup/PDF
  matches, anything odd); outlines fixed by hand; content fixes flagged to Dona
  and her decisions; other fixes; checks run; commit.
- Read the chapter's notes before changing a section: they record wording Dona
  chose to keep and fixes she approved.
- `notes/` isn't in the book (Quarto renders only the files listed in
  `_quarto.yml`).

## Checks before committing
- Local rendering: `pip install --break-system-packages quarto-cli==1.10.19`
  (the version pinned in the workflow; downloading from GitHub may be blocked).
  `soffice --headless --convert-to pdf` shows the Word output.
- `quarto render` with no warnings. Map items deeper than Word's Heading 9
  (map root sits at H2) become plain paragraphs, indented half an inch per
  extra level (map-outline.lua; Dona, Dec 16; first needed in 6.1).
- axe-core WCAG 2.x A/AA on the rendered pages, light and dark: 0 violations.
  Test dark mode by calling `window.quartoToggleColorScheme()` — Quarto ignores
  the browser's prefers-color-scheme, so emulating it still shows light mode.
- The university checks pages with the Silktide toolbar (WCAG 2.1 AA) and wants
  a screenshot of a clean result before launch. Silktide flags things axe
  doesn't: search-field contrast (1.4.11; it compares the field's background
  with what's right around it and ignores borders, hence the dark frame around
  the white field), and duplicate ids (4.1.1). styles.css and
  tools/fix-duplicate-ids.py (post-render) handle those; search-label.html
  renames the search field from Quarto's "Submit" to "Search" for screen readers.
- Look at the page at phone width (no sideways scrolling) and the Word file.

## Publishing
- Once Dona approves a section or change (her answers to anything flagged),
  push it to `main` without asking again (Dona, Nov 24); the workflow then
  publishes the site. Until she approves, commit and push only to the working
  branch.

## Handbook pages (one per chapter, its last section before any Exercises page)
- Front matter `handbook: true` (first: 1.9 Chapter 1 Handbook). Under the
  title, an HTML-only box links `/downloads/Chapter-N-Handbook.docx`.
- Structure (rebuilt Nov 10 from Dona's new handbooks): kinds of claims and
  connections are headings (Ultimate Conclusion, Premise, Inference…), with
  bulleted explanations; key terms in definitions italic. Word heading levels
  shift down one under the page title.
- Labels for optional chapters (Dona, Dec 10): Chapters 1–3 are required,
  in order; Chapters 4–6 may be taken individually after Chapter 3. So from
  the Chapter 5 handbook on, items that came from Chapter 4 or later (other
  than the current chapter) begin with a bold black "Chapter N:" label where
  that chapter's handbook had "NEW:" (`**Chapter 4:** text`; headings
  "Chapter 4: Title"), and the note under the title says so. Chapter 6's
  handbook labels Chapter 4 and Chapter 5 items.
- New material (handbooks after Chapter 1; Dona's Word files, Nov 10): marked
  with a bold "NEW:" label only (`**NEW:** text`); the rest of the item is not
  bold. In headings, plain "NEW: " in the heading text. Her Word highlight on
  "NEW" is dropped (not announced; contrast). A note under the title says so.
  The label shows in dark red (Dona, Dec 1): filters/new-label.lua colors
  `**NEW:**` and heading "NEW:" automatically; keep writing them as plain
  Markdown.
  (Replaces the Nov 6 "whole item bold, New:" convention.)
- Partly new sections (Dona, Dec 27), so the outline shows where new material
  is: a heading that isn't itself "NEW:" but has a `**NEW:**` item directly
  under it ends with "(includes NEW)" (new-label.lua colors the NEW). Only the
  closest heading, not its parents; not used for "Chapter N:" items. The note
  under the title explains it.
- Wording Dona wants in all handbooks (Nov 10): Constructing step 2 is
  "Research answers."; claim order is "Lead with the conclusion unless it would
  alienate your reader, in which case start with a claim that your reader would
  accept." Order under "Communicating an Argument" (Dona, Nov 10), numbered
  from 1) with only the topics a chapter has covered: Decide what claims you
  want to state (from Chapter 3) → Decide in what order you want to state the
  claims (from Chapter 2) → Make the connections clear (Chapter 1). So Ch1:
  1) Make the connections clear; Ch2: 1) Decide in what order…, 2) Make the
  connections clear.
- Extra blank line where Dona asks for one (e.g. 2.9's Analyzing section): wrap
  the block in `::: {.blank-line-before}` (styles.css pads it on web/print) and
  put an empty raw-openxml paragraph before it for Word:
  ```` ```{=openxml} ```` / `<w:p><w:pPr><w:spacing w:before="0" w:after="0"/></w:pPr></w:p>`.
- Final Handbook (Dona, Dec 28): `chapters/final-handbook.qmd`, the book's last
  page, unnumbered; 6.7 without the labels. Make wording changes in both. Notes:
  `notes/final-handbook-notes.md`.
- `tools/build-handbooks.py` (run after `quarto render`; the workflow does it)
  renders each handbook on its own to Word, title without the section number,
  map descriptions in a plain "Appendix" at the end, saved in `_book/downloads/`.
- Printing (styles.css `@media print`, all pages): only the page content, black
  on white; collapsible descriptions left out. On handbook pages,
  map-outline.lua adds a print-only appendix of the descriptions and a
  print-only "see the appendix, Figure N" line under each map. Check by
  printing to PDF (Playwright `page.pdf`), from dark mode too.

## Exercises pages (website only)
- Map-drawing exercises on Simon Cullen's drawing board, used with his permission
  (Dona, Dec 30: "it's completely OK to use that code - that's why I shared it!").
  Notes: `notes/chapter-3-notes.md`.
- Structure (Dona, Dec 30): a separate part "Chapter N: Exercises" after chapter N,
  added only once it has something in it, with one page per topic
  (`chapters/chNN/exercises/<topic>.qmd`, first: animal-welfare.qmd) holding its
  pro/con pair under `## Pro` and `## Con`. No section numbers. An exercise goes
  with the chapter whose ideas it needs. The part name must be exactly
  "Chapter N: Exercises": map-outline.lua skips it when it finds Word's chapter titles.
- To add one: a heading and an `::: {.exercise #ex-N-topic-pro name="Topic: Pro" src=...}`
  block holding the passage with (1), (2)...; the claims, right map, questions and
  replies go in `exercises/chNN/<topic>-pro.json` (copy animal-welfare-pro.json).
  filters/exercise.lua adds the board; look and layout: filters/exercise/exercise.css.
  Dona's .mup and PDF go in `sources/exercises/`.
- Never make or tell students to map the ultimate conclusion first (Dona, Dec 30:
  "very important to my approach"). The board lets a claim go on its own, above
  another as its conclusion, or below as a reason, in several small maps that get
  joined later (adapt.py, "Start with any claim"). Instructions: "Starting at the
  beginning of the passage, map the argument as you read" (from Chapter 2 on, add
  "thinking about only two things at a time"). Don't mention identifying the
  ultimate conclusion: Dona almost always numbers it 1. From Chapter 2 on (the
  handbook where the idea is new), end them with Dona's "(It's a good idea to avoid
  mapping the ultimate conclusion prematurely.)".
- Chapter 2 exercises: put `"together": false` in the JSON (no "Together" places;
  their hints name dependent reasons, a Chapter 3 idea). Copy
  exercises/ch02/censorship-pro.json.
- Evaluation questions for simple (Chapter 1) arguments (Dona, Dec 30): students say
  where a criticism attacks, the premise or the inference (copy
  exercises/ch01/personality-type-pro.json). Dona supplies the criticisms.
- `tools/exercise-board/adapt.py` turns Simon's untouched files (`original/`) into
  filters/exercise/board.js and board.css; make changes there, not in the output.
- Not in the Word file at all (Dona, Dec 28): the page title carries `{.web-only}`,
  which map-outline.lua drops up to the next `#` title. Check the Word file.
- Not So Objections (Dona, Dec 30; for Chapter 6): put `"objections": true` in the
  JSON and `["objection", ...]` in its map. The visiting team's claims get "r2" and
  a gray box as soon as they're mapped (Dona), worked out from the student's own
  map: an objection is on the other team from the claim above it, a reason on the
  same team (true of every map in the book). So passages keep plain numbers, "(4)",
  and replies say "Claim 4 r2". Tested with 6.1's argument; no exercise in the book
  uses it yet. The "Try" (topple) step ignores objections.
- Limits: one right map per exercise, claims supplied, no So What Objections,
  nothing saved or graded; the "Try" (topple) step's messages only fit two
  independent lines of reasoning. Use only terms the chapter has covered
  ("independent reasons" is Chapter 4: adapt.py removes it from a hint for every
  page, so revisit that before Chapter 4 exercises).
- Test keyboard-only, wrong maps, switching light/dark mid-exercise, and axe while
  a claim is selected. Silktide on the
  live page: no red items (Dona, Dec 30; its gray "?" and yellow prompts appear on
  ordinary sections too). Still to do: a screen reader user's trial.

## Fluid type (Simon's suggestion; approved by Dona, Dec 30)
- Above 1400px wide, text, columns, maps and the drawing board grow together with
  the window: the "Fluid type" block at the end of styles.css, plus
  tools/fluid-images.py (post-render: gives images `--w`) and one change in
  tools/exercise-board/adapt.py. Below 1400px, in print and in Word nothing changes.
  To undo: remove the block (the other two then do nothing). Checked at 1920 and
  2560: axe 0 violations, light/dark, six pages. The grid columns copy Quarto's
  "floating" layout in rem; recheck them if Quarto is upgraded.

## Ideas Dona is considering (not decided; don't build unasked)
- "Listen" button (Dec 11): read-aloud on section pages using the browser's own
  speech voices (Web Speech API), with Pause/Stop and paragraph highlighting;
  website only (not Word, hidden in print). Open questions: what it reads (map
  descriptions?), handbooks too? Claude's recommendation: body text and
  captions; map descriptions only when a student has opened one; handbooks
  too; read one paragraph at a time (Chrome cuts off long passages); try it
  on a few pages on the working branch first; ask the accessibility office.
  Must pass axe and Silktide in light and dark mode.
  Trial built at Dona's request (Dec 28), Preface only, NOT published: code in
  `tools/listen-trial/` (nothing in the book refers to it);
  `python3 tools/listen-trial/build.py <out.html>` makes a one-file page to
  send her. Tested with a simulated voice; axe clean. Not yet tried with a real
  voice or screen reader. Dona's verdict (Dec 28): torn; she'd want adjustable
  speed and starting partway through a page. Shelved in favor of a "Listening to
  This Book" section in the Preface (steps checked by web search Dec 28, from the
  makers' help pages where possible; menus change, so recheck now and then).
- Simon's draft "Dona Warren's guide" for AI assistants that use Because (Dec 30):
  https://ai.philmaps.com/guide/KCkFSXPgcW35UZCx8SlAug, AI-written from this book,
  for Dona to correct. Not part of the book. Follow it when mapping for her only
  if she says so.
  To do with Dona later (she said yes, Dec 30): go through the places where the
  draft says it guessed. Some gaps in the book are deliberate ("the weeds get
  thick fast"), so don't treat them as things to fix.

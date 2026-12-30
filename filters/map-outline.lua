--[[
map-outline.lua — one outline file, two outputs.

Usage in a section file:

  ::: {.map-outline fig="fig-5-1-full"}
  {{< include /outlines/ch05/Some_Map_list.md >}}
  :::

Web (HTML): the nested list is placed in a collapsible <details> box
right under the figure.

Word (docx): the box is replaced by a link, and the outline is turned
into headings (one per list item) in an "Appendix to Chapter N" placed
after the chapter's last section. Each map there is labelled in bold
("Section 5.1, Figure 3"), with a link back to the figure, and its top
claim is Heading 2 — leaving Heading 2–9 (8 levels) for the map.
Items deeper than Heading 9 (Word has no more) become plain paragraphs,
indented half an inch per extra level.

Chapters and sections are recognised from section titles that start
with their number: "# 5.1 Introduction".

Word also: each chapter starts on a new page with its title (from the
`part:` entry in _quarto.yml, e.g. "Chapter 1: ..."), as a large,
centered Heading 1 — Quarto itself leaves part titles out of Word.

Handbook pages (front matter `handbook: true`), web only: a print-only
"Appendix: Text Descriptions" is added at the end of the page with every
map's description, and each map gets a print-only pointer to it
("Text description: see the appendix, Figure 2"). On screen both are
hidden (display: none, so screen readers skip them too); the collapsible
boxes are hidden when printing. See styles.css (@media print).

Optional attributes:
  label="..."   custom wording for the collapsible box's summary line
]]

local MAX_WORD_LEVEL = 9
local BASE_LEVEL = 2        -- map's top claim in the Word appendix
local pending = {}          -- appendix blocks waiting for end of chapter
local pending_chapter = nil -- chapter number the pending blocks belong to
local current_chapter = nil
local current_section = nil
local after_chapters = false -- on an unnumbered page after the last chapter
                             -- (the Final Handbook)
local counter = 0
local handbook = false      -- page has `handbook: true` in its front matter
local print_appendix = {}   -- HTML handbook pages: print-only appendix blocks
local handbook_file = false -- rendering a handbook's own Word file
                            -- (tools/build-handbooks.py): no chapter title
                            -- page, plain "Appendix" wording, "Figure N" labels

local function is_docx()
  return quarto.doc.is_format("docx")
end

local function xml_escape(t)
  return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Turn a nested bullet list into headings, starting at `level`.
local function list_to_headings(list, level, out, map_id)
  for _, item in ipairs(list.content) do
    local inlines = pandoc.Inlines({})
    local sublists = {}
    for _, blk in ipairs(item) do
      if blk.t == "BulletList" or blk.t == "OrderedList" then
        table.insert(sublists, blk)
      elseif blk.t == "Plain" or blk.t == "Para" then
        if #inlines > 0 then inlines:insert(pandoc.Space()) end
        inlines:extend(blk.content)
      end
    end
    if level > MAX_WORD_LEVEL then
      -- Word has no Heading 10: deeper items become plain paragraphs,
      -- indented half an inch per level past 9, so they still read as
      -- belonging under the Heading 9 above them (Dona, Dec 16).
      local indent = (level - MAX_WORD_LEVEL) * 720
      table.insert(out, pandoc.RawBlock("openxml",
        '<w:p><w:pPr><w:ind w:left="' .. indent .. '"/></w:pPr>' ..
        '<w:r><w:t xml:space="preserve">' ..
        xml_escape(pandoc.utils.stringify(inlines)) .. '</w:t></w:r></w:p>'))
    else
      table.insert(out, pandoc.Header(level, inlines,
        pandoc.Attr("", {"unnumbered", "unlisted"})))
    end
    for _, sl in ipairs(sublists) do
      list_to_headings(sl, level + 1, out, map_id)
    end
  end
end

local function handle_div(div)
  local fig = div.attributes["fig"]
  counter = counter + 1
  local desc_id = "desc-" .. (fig or ("map" .. counter))

  if is_docx() then
    -- Appendix entry: bold label (a bookmark) linking back to the figure.
    local label = pandoc.Inlines({})
    if current_section then
      label:insert(pandoc.Str("Section " .. current_section .. ","))
      label:insert(pandoc.Space())
    end
    if after_chapters then
      label:extend({ pandoc.Str("Final"), pandoc.Space(),
        pandoc.Str("Handbook,"), pandoc.Space() })
    end
    if fig then
      label:insert(pandoc.Cite({ pandoc.Str("@" .. fig) },
        { pandoc.Citation(fig, "NormalCitation") }))
    else
      label:insert(pandoc.Str("Argument map"))
    end
    table.insert(pending, pandoc.Para({
      pandoc.Strong({ pandoc.Span(label, pandoc.Attr(desc_id)) })
    }))
    for _, blk in ipairs(div.content) do
      if blk.t == "BulletList" or blk.t == "OrderedList" then
        list_to_headings(blk, BASE_LEVEL, pending, fig or desc_id)
      end
    end
    pending_chapter = current_chapter
    -- In the section text: a pointer to the description.
    local where = (current_chapter and not handbook_file)
      and ("appendix to Chapter " .. current_chapter)
      or (after_chapters and "appendix to the Final Handbook")
      or "appendix"
    return pandoc.Para({
      pandoc.Str("A text description of this map is in the "),
      pandoc.Link(where, "#" .. desc_id),
      pandoc.Str(".")
    })
  end

  if quarto.doc.is_format("html") then
    local label = div.attributes["label"] or "Text description of the map above"
    local blocks = pandoc.Blocks({
      pandoc.RawBlock("html",
        '<details class="map-outline" id="' .. desc_id .. '">\n<summary>' ..
        label .. '</summary>')
    })
    blocks:extend(div.content)
    blocks:insert(pandoc.RawBlock("html", "</details>"))
    if handbook and fig then
      local function figref()
        return pandoc.Cite({ pandoc.Str("@" .. fig) },
          { pandoc.Citation(fig, "NormalCitation") })
      end
      blocks:insert(pandoc.Div(pandoc.Para({
        pandoc.Str("Text description: see the appendix,"), pandoc.Space(),
        figref(), pandoc.Str(".")
      }), pandoc.Attr("", {"print-only", "print-pointer"})))
      table.insert(print_appendix, pandoc.Para({ pandoc.Strong({ figref() }) }))
      for _, blk in ipairs(div.content) do
        table.insert(print_appendix, blk:clone())
      end
    end
    return blocks
  end

  return div.content
end

local function appendix()
  local title = (pending_chapter and not handbook_file)
    and ("Appendix to Chapter " .. pending_chapter .. ": Text descriptions of argument maps")
    or (after_chapters and "Appendix to the Final Handbook: Text descriptions of argument maps")
    or "Appendix: Text descriptions of argument maps"
  local out = pandoc.Blocks({
    pandoc.Header(1, title, pandoc.Attr("", {"unnumbered", "unlisted"}))
  })
  out:extend(pending)
  pending = {}
  pending_chapter = nil
  return out
end

-- Word only: chapter titles come from the `part:` entries in _quarto.yml
-- ("Chapter 1: ..."), since Quarto leaves part titles out of Word.
local function read_part_titles()
  local titles = {}
  local dir = (quarto.project and quarto.project.directory) or "."
  local f = io.open(dir .. "/_quarto.yml", "r")
  if not f then return titles end
  for line in f:lines() do
    local title = line:match('^%s*%-%s*part:%s*"(.-)"%s*$')
      or line:match("^%s*%-%s*part:%s*'(.-)'%s*$")
      or line:match("^%s*%-%s*part:%s*(.-)%s*$")
    if title then
      local n = title:match("^Chapter%s+(%d+)")
      -- "Chapter N: Exercises" is website only and isn't the chapter's title
      if n and not title:match("^Chapter%s+%d+:%s*Exercises") then titles[n] = title end
    end
  end
  f:close()
  return titles
end

local function xml_escape(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- A chapter title page start: new page, Heading 1 (so it is a real heading
-- for screen readers and appears in the Word contents list), centered and
-- larger than the section titles.
local function chapter_title(title)
  return pandoc.RawBlock("openxml",
    '<w:p><w:pPr><w:pStyle w:val="Heading1"/><w:pageBreakBefore/>' ..
    '<w:spacing w:before="1200" w:after="600"/><w:jc w:val="center"/></w:pPr>' ..
    '<w:r><w:rPr><w:sz w:val="56"/><w:szCs w:val="56"/></w:rPr>' ..
    '<w:t xml:space="preserve">' .. xml_escape(title) .. '</w:t></w:r></w:p>')
end

-- Walk the whole document. Section titles ("# 5.1 ...") set the current
-- chapter and section; the Word appendix is flushed when the chapter
-- number changes and at the very end. In Word, each new chapter then
-- starts on a new page with its chapter title.
function Pandoc(doc)
  local result = pandoc.Blocks({})
  local part_titles = is_docx() and read_part_titles() or {}
  handbook_file = doc.meta["handbook-file"] ~= nil
  handbook = doc.meta.handbook == true
    or (doc.meta.handbook and pandoc.utils.stringify(doc.meta.handbook) == "true")
  local skipping = false
  for _, blk in ipairs(doc.blocks) do
    -- Word: a page whose title has {.web-only} (Exercises) is left out whole.
    if is_docx() and blk.t == "Header" and blk.level == 1 then
      skipping = blk.classes:includes("web-only")
    end
    if skipping then goto continue end
    if blk.t == "Header" and blk.level == 1 then
      local text = pandoc.utils.stringify(blk.content)
      local ch, sec = text:match("^(%d+)%.(%d+)")
      local new_chapter = ch
      if is_docx() and #pending > 0 and new_chapter ~= pending_chapter then
        result:extend(appendix())
      end
      if is_docx() and ch and ch ~= current_chapter and not handbook_file then
        result:insert(chapter_title(part_titles[ch] or ("Chapter " .. ch)))
      end
      -- Unnumbered page after the chapters (Final Handbook): new page.
      if is_docx() and not ch and current_chapter and not handbook_file then
        after_chapters = true
        result:insert(pandoc.RawBlock("openxml",
          '<w:p><w:r><w:br w:type="page"/></w:r></w:p>'))
      end
      current_chapter = ch
      current_section = ch and (ch .. "." .. sec) or nil
    end
    if blk.t == "Div" and blk.classes:includes("map-outline") then
      local r = handle_div(blk)
      if r.t then result:insert(r) else result:extend(r) end
    else
      result:insert(blk)
    end
    ::continue::
  end
  if is_docx() and #pending > 0 then
    result:extend(appendix())
  end
  if quarto.doc.is_format("html") and #print_appendix > 0 then
    local content = pandoc.Blocks({
      pandoc.Header(2, "Appendix: Text Descriptions",
        pandoc.Attr("", {"unnumbered", "unlisted"}))
    })
    content:extend(print_appendix)
    result:insert(pandoc.Div(content,
      pandoc.Attr("print-appendix", {"print-only"})))
    print_appendix = {}
  end
  doc.blocks = result
  return doc
end

return { { Pandoc = Pandoc } }

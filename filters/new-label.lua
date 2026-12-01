-- Handbooks: show the "NEW:" label in dark red (Dona, Dec 1).
-- Finds **NEW:** (bold) and headings that start with "NEW: ".
-- HTML: wraps the label in <span class="new-label">; styles.css sets the
--   color (#A4161A light, #FF8A80 dark, #A4161A in print).
-- Word: the label becomes a run colored A4161A (7.8:1 on white).
-- The word "NEW:" stays, so the color is never the only cue (WCAG 1.4.1).

local RED = "A4161A"

local function is_label(inlines)
  return #inlines == 1 and inlines[1].t == "Str" and inlines[1].text == "NEW:"
end

local function label(bold)
  if FORMAT:match("docx") then
    local b = bold and "<w:b/>" or ""
    return pandoc.RawInline("openxml",
      '<w:r><w:rPr>' .. b .. '<w:color w:val="' .. RED .. '"/></w:rPr>' ..
      '<w:t xml:space="preserve">NEW:</w:t></w:r>')
  elseif FORMAT:match("html") then
    local inner = bold and pandoc.Strong({ pandoc.Str("NEW:") }) or pandoc.Str("NEW:")
    return pandoc.Span({ inner }, { class = "new-label" })
  end
  return nil
end

function Strong(el)
  if is_label(el.content) then
    return label(true)
  end
end

function Header(el)
  local first = el.content[1]
  if first and first.t == "Str" and first.text == "NEW:" then
    local new = label(false)
    if new then
      el.content[1] = new
      return el
    end
  end
end

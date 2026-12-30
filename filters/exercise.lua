-- Map-drawing exercises (website only).
--
--   ::: {.exercise #ex-3-animal-welfare-pro name="Animal Welfare: Pro" src="/exercises/ch03/animal-welfare-pro.json"}
--   > the passage, with (1), (2) ... before its claims
--   :::
--
-- The JSON file holds the claims, the right map, and the questions. On the
-- website this adds the drawing board (filters/exercise/); in Word the whole
-- block is dropped (Dona, Dec 28: no exercises in the Word file). The page's
-- title is kept out of Word by {.web-only} (see map-outline.lua).

local function read(path)
  local dir = (quarto.project and quarto.project.directory) or "."
  local f = assert(io.open(dir .. path, "r"), "Exercise file not found: " .. path)
  local text = f:read("a")
  f:close()
  return text
end

local function esc(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub('"', "&quot;"))
end

-- The board's web address contains a code made from its files, so it changes
-- whenever they do. Otherwise browsers go on using their saved copy of the old
-- board with the new page (this happened to Dona, Dec 30).
local function version()
  return pandoc.utils.sha1(read("/filters/exercise/board.js") ..
    read("/filters/exercise/board.css") .. read("/filters/exercise/exercise.css")):sub(1, 10)
end

function Div(div)
  if not div.classes:includes("exercise") then return nil end
  if not quarto.doc.is_format("html") then return {} end
  quarto.doc.add_html_dependency({
    name = "map-exercise",
    version = version(),
    scripts = { { path = "exercise/board.js", attribs = { defer = "defer" } } },
    stylesheets = { "exercise/board.css", "exercise/exercise.css" }
  })
  local name = esc(div.attributes.name or "this exercise")
  local task = read(div.attributes.src)
  local steps = ""
  for _, s in ipairs(quarto.json.decode(task).steps) do
    steps = steps .. "<li>" .. esc(s) .. "</li>"
  end
  div.attributes.src = nil
  div.attributes.name = nil
  div.content:insert(pandoc.RawBlock("html",
    '<noscript><p>To draw the map on this page, turn on JavaScript in your browser.</p></noscript>\n' ..
    '<div class="exercise-work"><div>' ..
    '<ol class="parts" aria-label="Parts of ' .. name .. '">' .. steps .. '</ol>' ..
    '<div class="exercise-part"></div></div>\n' ..
    '<section class="bd-wrap" aria-label="Your map for ' .. name .. '"></section></div>\n' ..
    '<script type="application/json" class="exercise-task">' ..
    task:gsub("<", "\\u003c") .. '</script>'))
  return div
end

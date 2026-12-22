-- Shared helpers for reading the poems in poems/*.qmd. Used by
-- trail-nav.lua (previous/next links) and trail-flyer.lua (printable flyers).
-- Load it with:  local poems = dofile(<project dir> .. "/poem-data.lua")

local M = {}

-- The front matter of a poem: simple "key: value" lines, plus the list of
-- categories.
function M.read_front_matter(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  local yaml = text:match("^%-%-%-\r?\n(.-)\r?\n%-%-%-")
  if not yaml then return nil end

  local fm = { categories = {} }
  local in_categories = false
  for line in (yaml .. "\n"):gmatch("(.-)\r?\n") do
    local key, value = line:match("^([%w%-]+):%s*(.-)%s*$")
    if key then
      in_categories = (key == "categories")
      if not in_categories then
        fm[key] = value:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")
      end
    elseif in_categories then
      local cat = line:match("^%s+%-%s+(.-)%s*$")
      if cat then table.insert(fm.categories, cat) end
    end
  end
  return fm, text
end

-- "D4 #2" -> "D4", 2
function M.parse_subtitle(subtitle)
  if not subtitle then return nil end
  local trail, num = subtitle:match("^(.-)%s*#(%d+)%s*$")
  if trail and trail ~= "" then return trail, tonumber(num) end
end

function M.title_case(s)
  return (s:gsub("(%a)([%w']*)", function(first, rest) return first:upper() .. rest end))
end

function M.escape(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

-- The places a poem is in, most specific first: the trail, then its other
-- categories, e.g. { "D4", "Devil's Canyon", "Fruita" }.
function M.places(trail, categories)
  local places = { trail }
  for i = #categories, 1, -1 do
    local c = categories[i]
    if c:lower() ~= trail:lower() then table.insert(places, M.title_case(c)) end
  end
  return places
end

-- Link to the homepage filtered to a trail, using the poem's own category
-- spelling so the filter matches.
function M.category_link(trail, categories)
  local cat = trail
  for _, c in ipairs(categories) do
    if c:lower() == trail:lower() then cat = c end
  end
  return "/#category=" .. cat:gsub(" ", "%%20")
end

-- Imagination rating: how much imagination it takes to see the shape in the
-- rock. Set per poem with `imagination: 1` (up to the number of labels below)
-- in its front matter. The scale has as many steps as there are labels.
-- These labels are used everywhere the rating appears (poem pages, the FAQ
-- and the flyers), so change them only here.
M.IMAGINATION = {
  "Easy to spot",
  "Squint a little",
  "Use your imagination",
  "Dream big",
}

-- The poem's rating as a whole number on the scale, or nil if it has none.
function M.imagination(fm)
  local n = tonumber(fm and fm.imagination or "")
  if n and n == math.floor(n) and M.IMAGINATION[n] then return n end
  if fm and fm.imagination and fm.imagination ~= "" then
    quarto.log.warning("imagination should be a whole number from 1 to " .. #M.IMAGINATION .. ", not '"
      .. fm.imagination .. "' (" .. (fm.title or "a poem") .. ")")
  end
end

-- The rating as dots plus its label, e.g. ●●○○ Squint a little.
-- Screen readers hear "Imagination rating: 2 out of 4, Squint a little".
function M.imagination_badge(n)
  local dots = {}
  for i = 1, #M.IMAGINATION do
    table.insert(dots, '<span class="imagination-dot' .. (i <= n and " on" or "") .. '"></span>')
  end
  local label = M.IMAGINATION[n]
  return string.format(
    '<span class="imagination" role="img" aria-label="Imagination rating: %d out of %d, %s">'
      .. '<span class="imagination-dots" aria-hidden="true">%s</span>'
      .. '<span class="imagination-label" aria-hidden="true">%s</span></span>',
    n, #M.IMAGINATION, M.escape(label), table.concat(dots), M.escape(label))
end

-- Every published poem in `dir`, each as
-- { file, name, href, title, trail, n, fm, text }, sorted by trail, then number.
function M.all(dir)
  local list = {}
  for _, name in ipairs(pandoc.system.list_directory(dir)) do
    if name:match("%.qmd$") then
      local file = pandoc.path.join({ dir, name })
      local fm, text = M.read_front_matter(file)
      local trail, n = M.parse_subtitle(fm and fm.subtitle)
      if trail and fm.draft ~= "true" then
        table.insert(list, { file = file, name = name, title = fm.title or name,
                             href = name:gsub("%.qmd$", ".html"),
                             trail = trail, n = n, fm = fm, text = text })
      end
    end
  end
  table.sort(list, function(a, b)
    if a.trail ~= b.trail then return a.trail < b.trail end
    return a.n < b.n
  end)
  return list
end

return M

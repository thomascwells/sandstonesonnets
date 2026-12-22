-- Poem page extras, made from each poem's front matter:
--   - The imagination rating (e.g. `imagination: 2`) as dots and a label.
--     It's placed above the poem; site.js then moves it up beside the
--     "Published" date. The labels live in poem-data.lua.
--   - A byline at the end of the poem ("— Rudy"), from `author:`. site.js
--     then removes the Author column at the top, to make room for the rating.
--   - On any page with an empty ::: {#imagination-scale} section (the FAQ),
--     the whole rating scale.
-- Poems without a rating or author simply don't show that part.

local poems = dofile(pandoc.path.join({ quarto.project.directory, "poem-data.lua" }))

local function poem_page(doc, input)
  local fm = poems.read_front_matter(input) or {}

  local n = poems.imagination(fm)
  if n then
    doc.blocks:insert(1, pandoc.RawBlock("html",
      '<p class="imagination-rating">' .. poems.imagination_badge(n) .. '</p>'))
  end

  -- The byline goes right after the poem: after the paragraphs (stanzas)
  -- at the start of the page, before the Hints / Answer tabs.
  local author = fm.author or ""
  if author ~= "" then
    local byline = pandoc.RawBlock("html",
      '<p class="poem-byline">&mdash; ' .. poems.escape(author) .. '</p>')
    local after = 0
    for i, b in ipairs(doc.blocks) do
      if b.t == "Para" or b.t == "LineBlock" then
        after = i
      elseif not (b.t == "RawBlock" and b.text:match("imagination%-rating")) then
        break
      end
    end
    doc.blocks:insert(after + 1, byline)
  end
  return doc
end

local function scale()
  local items = {}
  for n = 1, #poems.IMAGINATION do
    table.insert(items, '<li>' .. poems.imagination_badge(n) .. '</li>')
  end
  return pandoc.RawBlock("html",
    '<ul class="imagination-scale">' .. table.concat(items) .. '</ul>')
end

function Pandoc(doc)
  local input = quarto.doc.input_file
  local dir = pandoc.path.directory(input)
  if pandoc.path.filename(dir) == "poems" then
    return poem_page(doc, input)
  end
  doc.blocks = doc.blocks:walk({
    Div = function(div)
      if div.identifier == "imagination-scale" then return scale() end
    end,
  })
  return doc
end

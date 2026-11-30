-- Email links are written as mailto:{{< meta email >}}?subject=..., so the
-- address lives in one place (_quarto.yml). Filling in the address decodes
-- the subject and body ("%20" becomes a space, "%5B" becomes "[", and so
-- on), which some mail apps handle badly, so encode them again here.
local function encode(s)
  -- Decode first, so a link that is still encoded isn't encoded twice.
  s = s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
  return (s:gsub("[^%w%-%._~=&:]", function(c)
    return string.format("%%%02X", string.byte(c))
  end))
end

function Link(el)
  local address, query = el.target:match("^(mailto:[^?]*)%?(.*)$")
  if address then
    el.target = address .. "?" .. encode(query)
    return el
  end
end

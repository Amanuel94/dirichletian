-- from type agnostic custom writer for pandoc

local layout = pandoc.layout
local txt = layout.literal
local type = pandoc.utils.type
local stringify = pandoc.utils.stringify


function join(strs, sep)
   s = ""
   for i = 1, #strs do
      s = s .. strs[i]
      if i < #strs then
         s = s .. sep .. " "
      end
   end
   return s
end


function map(func, list)
   mapped = {}
   for i = 1, #list do
      mapped[i] = func(list[i])
   end
   return mapped
end

function strip(str)
   return string.gsub(str, "^%s*(.-)%s*$", "%1")
end

function str(elem)
   if type(elem) == "List" then
      return "\n  - " .. join(map(stringify, elem), "\n  -")
   end

   return strip(stringify(elem))
end

function parseMeta(meta) 
   local s = txt "-"
   for k, v in pairs(meta) do
      s = s /  " " .. (txt(str(k)) .. txt(": "))
      s = s .. txt(str(v))
   end
   return s
end

function Writer (doc, opts)
  PANDOC_WRITER_OPTIONS = opts
  local m = parseMeta(doc.meta)
  if PANDOC_WRITER_OPTIONS.wrap_text == "wrap-none" then
    return layout.render(m)
  else
    return layout.render(m, opts.columns)
  end
end

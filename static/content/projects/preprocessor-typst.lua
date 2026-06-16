#!/usr/bin/env lua
--[[
preprocess_typst.lua  (v4)

Pre-renders #diagram(...) blocks (fletcher/cetz) to SVG and replaces them
with #image("...") references, producing a source file pandoc's Typst
reader can parse without choking on package imports.

Arguments:
  input.typ            Source Typst file
  output.typ           Output Typst file (with #image refs substituted)
  save_dir             Directory where SVGs are written      (default: "media")
  ref_prefix           Path used inside #image("...")        (default: same as save_dir)
  pandoc_resource_path --resource-path hint for pandoc       (default: same as save_dir)
  theme                "light" (default) or "dark"

Example:
  lua preprocess_typst.lua doc.typ doc_out.typ public/img /img public/img dark
  -- saves SVGs to  public/img/foo_diagram1.svg
  -- emits          #image("/img/foo_diagram1.svg")
  -- renders with dark-monochrome styling (no source changes needed)
  -- pandoc hint:   pandoc doc_out.typ -f typst -t html --resource-path public/img -o out.html

Themes inject #set rules into each temporary .typ file so your diagram source
needs no modifications. Both themes are monochrome:
  light  white background, black nodes / edges / text  (default)
  dark   #1a1a1a background, #e0e0e0 nodes / edges / text

REQUIREMENTS:
  - typst CLI on PATH
  - lua5.3 / lua5.4 / luajit
  - Edit FLETCHER_IMPORT below if your package/version differs.
--]]

local path = require "path"
local FLETCHER_IMPORT =
  '#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge'

local THEMES = {
  light = {
    '#set page(fill: white)',
    '#set text(fill: black)',
    '#show: body => {',
    '  set line(stroke: black)',
    '  body',
    '}',
  },
  dark = {
    '#set page(fill: rgb("#000000"))',
    '#set text(fill: rgb("#ffffff"))',
    '#show: body => {',
    '  set line(stroke: rgb("#e0e0e0"))',
    '  body',
    '}',
  },
}

local function read_file(p)
  local f = assert(io.open(p, "r"), "cannot open " .. p)
  local content = f:read("*a")
  f:close()
  return content
end

local function write_file(p, content)
  local f = assert(io.open(p, "w"), "cannot write " .. p)
  f:write(content)
  f:close()
end

local function find_matching(text, open_pos, open_ch, close_ch)
  local depth = 0
  local i = open_pos
  local n = #text
  while i <= n do
    local c = text:sub(i, i)
    if c == open_ch then
      depth = depth + 1
    elseif c == close_ch then
      depth = depth - 1
      if depth == 0 then
        return i
      end
    end
    i = i + 1
  end
  return nil
end

local function find_next_diagram(text, from)
  local align_start, align_end = text:find("#align%(center%)%[#diagram%(", from)
  local bare_start, bare_end   = text:find("#diagram%(", from)

  if align_start and (not bare_start or align_start <= bare_start) then
    return "align", align_start, align_end
  elseif bare_start then
    return "bare", bare_start, bare_end
  else
    return nil
  end
end

local function normalise_prefix(p)
  if p == "" or p == nil then return "" end
  if p:sub(-1) ~= "/" then p = p .. "/" end
  return p
end

-- Count total diagrams for progress display (skips commented-out ones).
local function count_diagrams(src)
  local n, pos = 0, 1
  while true do
    local kind, start_idx, marker_end = find_next_diagram(src, pos)
    if not kind then break end
    local line_start  = src:sub(1, start_idx - 1):find("[^\n]*$")
    local line_prefix = src:sub(line_start, start_idx - 1)
    if not line_prefix:match("^%s*//") then
      n = n + 1
    end
    pos = marker_end + 1
  end
  return n
end

local function main()
  local input_path    = arg[1]
  local output_path   = arg[2]
  local save_dir      = arg[3] or "media"
  local ref_prefix    = arg[4] or save_dir
  local resource_path = arg[5] or save_dir
  local theme_name    = arg[6] or "light"

  if not input_path or not output_path then
    io.stderr:write(
      "Usage: lua preprocess_typst.lua input.typ output.typ"
      .. " [save_dir [ref_prefix [pandoc_resource_path [theme]]]]\n"
      .. "  theme: light (default) | dark\n"
    )
    os.exit(1)
  end

  local theme_rules = THEMES[theme_name]
  if not theme_rules then
    local valid = {}
    for k in pairs(THEMES) do table.insert(valid, k) end
    table.sort(valid)
    io.stderr:write(
      "ERROR: unknown theme '" .. theme_name .. "'."
      .. " Valid themes: " .. table.concat(valid, ", ") .. "\n"
    )
    os.exit(1)
  end

  ref_prefix = normalise_prefix(ref_prefix)

  os.execute("mkdir -p " .. save_dir)
  os.execute("mkdir -p _typst_tmp")

  local src = read_file(input_path)
  local total = count_diagrams(src)
  local out = {}
  local pos = 1
  local fig_count = 0

  local let_defs  = {}
  local let_order = {}

  local function scan_lets_up_to(idx)
    let_defs  = {}
    let_order = {}
    for line in src:sub(1, idx - 1):gmatch("([^\n]*)\n?") do
      local name = line:match("^%s*#let%s+([%a_][%w_]*)%s*=")
                or line:match("^%s*#let%s+([%a_][%w_]*)%s*%(")
      if name then
        if not let_defs[name] then
          table.insert(let_order, name)
        end
        let_defs[name] = line
      end
    end
  end

  local function current_let_lines()
    local lines = {}
    for _, name in ipairs(let_order) do
      table.insert(lines, let_defs[name])
    end
    return lines
  end

  while true do
    local kind, start_idx, marker_end = find_next_diagram(src, pos)
    if not kind then
      table.insert(out, src:sub(pos))
      break
    end

    local line_start  = src:sub(1, start_idx - 1):find("[^\n]*$")
    local line_prefix = src:sub(line_start, start_idx - 1)
    if line_prefix:match("^%s*//") then
      table.insert(out, src:sub(pos, marker_end))
      pos = marker_end + 1
      goto continue
    end

    table.insert(out, src:sub(pos, start_idx - 1))

    local call_text
    local block_end

    if kind == "align" then
      local bracket_open  = src:find("%[", start_idx)
      local bracket_close = find_matching(src, bracket_open, "[", "]")
      if not bracket_close then
        io.stderr:write("WARNING: unbalanced [ ] near position " .. start_idx .. "; skipping\n")
        table.insert(out, src:sub(start_idx, start_idx))
        pos = start_idx + 1
        goto continue
      end
      call_text = src:sub(bracket_open + 1, bracket_close - 1)
      block_end = bracket_close
    else
      local paren_close = find_matching(src, marker_end, "(", ")")
      if not paren_close then
        io.stderr:write("WARNING: unbalanced ( ) near position " .. start_idx .. "; skipping\n")
        table.insert(out, src:sub(start_idx, start_idx))
        pos = start_idx + 1
        goto continue
      end
      call_text = src:sub(start_idx, paren_close)
      block_end = paren_close
    end

    fig_count = fig_count + 1
    local input_basename = path.basename(input_path)
    local prefix, _ = path.splitext(input_basename)
    local fig_name      = prefix .. "_diagram" .. fig_count
    local tmp_typ       = "_typst_tmp/" .. fig_name .. ".typ"
    local svg_filename  = fig_name .. ".svg"
    local svg_save_path = save_dir .. "/" .. svg_filename
    local svg_ref       = ref_prefix .. svg_filename

    scan_lets_up_to(start_idx)

    local tmp_lines = {
      "#set page(width: auto, height: auto, margin: 8pt)",
    }
    for _, rule in ipairs(theme_rules) do
      table.insert(tmp_lines, rule)
    end
    table.insert(tmp_lines, FLETCHER_IMPORT)
    for _, let_line in ipairs(current_let_lines()) do
      table.insert(tmp_lines, let_line)
    end
    table.insert(tmp_lines, call_text)
    write_file(tmp_typ, table.concat(tmp_lines, "\n") .. "\n")

    io.stderr:write(string.format("[%2d/%d] %s ... ", fig_count, total, fig_name))
    io.stderr:flush()

    local cmd    = string.format("typst compile %q %q", tmp_typ, svg_save_path)
    local handle = io.popen(cmd .. " 2>&1")
    local result = handle:read("*a")
    local ok     = handle:close()

    if not ok then
      io.stderr:write("FAILED\n" .. result .. "\n")
      table.insert(out, src:sub(start_idx, block_end))
    else
      io.stderr:write("ok\n")
      table.insert(out, string.format('#image("%s")', svg_ref))
    end

    pos = block_end + 1
    ::continue::
  end

  write_file(output_path, table.concat(out))

  io.stderr:write(string.format(
    "Done. %d diagram(s) processed.\n  Output : %s\n  SVGs   : %s/\n  #image : %s<name>.svg\n  Theme  : %s\n",
    fig_count, output_path, save_dir, ref_prefix, theme_name
  ))

  io.stderr:write(string.format(
    "\nSuggested pandoc command:\n  pandoc %q -f typst -t html --resource-path %q -o out.html\n",
    output_path, resource_path
  ))
end

main()

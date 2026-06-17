#!/usr/bin/env lua
--[[
preprocess_tikz.lua  (v3.1)

Pre-renders TikZ diagram environments and inline commands to SVG and replaces
them with \includegraphics{...} references, producing a .tex file that pandoc's
LaTeX reader can parse without choking on TikZ/PGF/external packages.

Supported diagram forms
  Environment-based (\begin{ENV}...\end{ENV}):
    tikzpicture              core TikZ
    tikzcd                   commutative diagrams      (tikz-cd)
    tikzfadingfrompicture    fading masks
    pgfpicture               raw PGF
    pgfonlayer               PGF layer block
    scope                    TikZ scope (top-level only)
    forest                   tree / linguistic diagrams (forest)
    circuitikz               circuit diagrams           (circuitikz)
    chronosys                timeline diagrams          (chronosys)
    feynman                  Feynman diagrams           (tikz-feynman)
    asy                      Asymptote embedding        (asymptote)
    axis                     pgfplots axis (standalone)
    groupplot                pgfplots groupplot (standalone)

  Inline / macro forms:
    \tikz[...]{...}
    \tikzcd[...]{...}
    \forest[...]{...}

Arguments:
  input.tex            Source LaTeX file
  output.tex           Output LaTeX file (with \includegraphics refs substituted)
  save_dir             Directory where SVGs are written          (default: "media")
  ref_prefix           Path used inside \includegraphics{...}   (default: same as save_dir)
  pandoc_resource_path --resource-path hint for pandoc          (default: same as save_dir)
  theme                "light" (default) or "dark"

Example:
  lua preprocess_tikz.lua doc.tex doc_out.tex public/img /img public/img dark

REQUIREMENTS:
  - LaTeX distribution with lualatex or pdflatex on PATH
  - pdf2svg OR inkscape on PATH
  - lua 5.3 / 5.4 / luajit
--]]

-- ---------------------------------------------------------------------------
-- Portable path helpers (no external modules)
-- ---------------------------------------------------------------------------
local function basename(p) return (p:match("([^/\\]+)$") or p) end
local function splitext(p)
  local b, e = p:match("^(.-)(%.[^./\\]*)$")
  return b and b or p, e and e or ""
end

-- ---------------------------------------------------------------------------
-- Theme definitions
-- ---------------------------------------------------------------------------
local THEMES = {
  light = { bg="white",    draw="black",    fill="black",    text="black"    },
  dark  = { bg="black!90", draw="white!88", fill="white!88", text="white!88" },
}

-- ---------------------------------------------------------------------------
-- Per-environment extra requirements injected into the wrapper preamble.
-- pkg  : one or more \usepackage lines (newline-separated)
-- lib  : one or more \usetikzlibrary lines (newline-separated)
-- pgflib: \usepgfplotslibrary lines
-- ---------------------------------------------------------------------------
local ENV_REQS = {
  tikzpicture           = {},
  tikzfadingfrompicture = {},
  scope                 = {},
  pgfpicture            = {},
  pgfonlayer            = {},
  tikzcd = {
    pkg = "\\usepackage{tikz-cd}",
    -- 'cd' must also appear in \usetikzlibrary when tikz is loaded explicitly
    lib = "cd",
  },
  circuitikz = {
    pkg = "\\usepackage[european]{circuitikz}",
  },
  forest = {
    pkg = "\\usepackage[linguistics]{forest}",
  },
  feynman = {
    -- tikz-feynman works best with lualatex; tolerated on pdflatex
    pkg = "\\usepackage{tikz-feynman}",
  },
  chronosys = {
    pkg = "\\usepackage{chronosys}",
  },
  asy = {
    pkg = "\\usepackage{asymptote}",
  },
  axis = {
    pkg    = "\\usepackage{pgfplots}\n\\pgfplotsset{compat=newest}",
    pgflib = "\\usepgfplotslibrary{groupplots,fillbetween,statistics}",
  },
  groupplot = {
    pkg    = "\\usepackage{pgfplots}\n\\pgfplotsset{compat=newest}",
    pgflib = "\\usepgfplotslibrary{groupplots,fillbetween,statistics}",
  },
}

-- Environments scanned in this priority order (longer/more-specific names first
-- to avoid "tikzpicture" matching before "tikzfadingfrompicture").
local ENV_NAMES = {
  "tikzfadingfrompicture",
  "tikzpicture",
  "tikzcd",
  "pgfpicture",
  "pgfonlayer",
  "circuitikz",
  "forest",
  "feynman",
  "chronosys",
  "asy",
  "axis",
  "groupplot",
  "scope",   -- last: only bare top-level scopes
}

-- Inline macro names that take optional [...] then mandatory {...}
local INLINE_MACROS = { "tikz", "tikzcd", "forest" }

-- ---------------------------------------------------------------------------
-- I/O helpers
-- ---------------------------------------------------------------------------
local function read_file(p)
  local f = assert(io.open(p, "r"), "cannot open " .. p)
  local c = f:read("*a"); f:close(); return c
end
local function write_file(p, content)
  local f = assert(io.open(p, "w"), "cannot write " .. p)
  f:write(content); f:close()
end
local function shell(cmd)
  local h = io.popen(cmd .. " 2>&1")
  local o = h:read("*a"); local ok = h:close()
  return ok, o
end
local function normalise_prefix(p)
  if not p or p == "" then return "" end
  return p:sub(-1) ~= "/" and (p .. "/") or p
end

-- ---------------------------------------------------------------------------
-- Tool detection
-- ---------------------------------------------------------------------------
local function detect_latex()
  -- Prefer pdflatex: standalone.cls unconditionally \RequirePackage{luatex85}
  -- under lualatex, which is not always installed.  pdflatex works for all
  -- supported envs (tikz-feynman tolerates pdflatex too in modern versions).
  local ok = shell("pdflatex --version"); if ok then return "pdflatex" end
  ok       = shell("lualatex --version"); if ok then return "lualatex" end
  return nil
end
local function detect_pdf2svg()
  -- pdf2svg prints nothing useful to --version but exits 0 when it works and
  -- 127 when the shared lib is missing.  Use a no-arg call and check exit code.
  local handle = io.popen("pdf2svg 2>&1; echo __EXIT__$?")
  local out    = handle:read("*a"); handle:close()
  if out:match("__EXIT__1$") then return "pdf2svg" end  -- exit 1 = binary works, bad args
  -- pdftocairo (poppler-utils) — available even when libpoppler-glib is missing
  local ok = shell("pdftocairo -v"); if ok then return "pdftocairo" end
  -- inkscape >= 1.0
  ok = shell("inkscape --version"); if ok then return "inkscape" end
  return nil
end

-- ---------------------------------------------------------------------------
-- Balanced-delimiter finders
-- ---------------------------------------------------------------------------

-- Find the closing \end{env} that matches the \begin{env} already consumed.
-- `after` = position just past the opening \begin{env}.
-- Returns position of the last char of \end{env}, or nil.
local function find_env_end(text, after, env)
  local op    = "\\begin{" .. env .. "}"
  local cl    = "\\end{"   .. env .. "}"
  local depth = 1
  local i     = after
  while i <= #text do
    local o = text:find(op, i, true)
    local c = text:find(cl, i, true)
    if not c then return nil end
    if o and o < c then
      depth = depth + 1
      i     = o + #op
    else
      depth = depth - 1
      if depth == 0 then return c + #cl - 1 end
      i = c + #cl
    end
  end
  return nil
end

-- Match balanced braces; open_pos must point at '{'.  Returns pos of '}'.
local function find_matching_brace(text, open_pos)
  local depth = 0
  local i     = open_pos
  while i <= #text do
    local c = text:sub(i, i)
    if     c == "{" then depth = depth + 1
    elseif c == "}" then
      depth = depth - 1
      if depth == 0 then return i end
    end
    i = i + 1
  end
  return nil
end

-- Advance past optional whitespace then an optional [...] block.
local function skip_optional(text, p)
  while text:sub(p, p):match("%s") do p = p + 1 end
  if text:sub(p, p) == "[" then
    -- Use balanced bracket scan in case of nested []
    local depth = 0
    local i = p
    while i <= #text do
      local c = text:sub(i, i)
      if     c == "[" then depth = depth + 1
      elseif c == "]" then
        depth = depth - 1
        if depth == 0 then return i + 1 end
      end
      i = i + 1
    end
  end
  return p
end

-- ---------------------------------------------------------------------------
-- Math-wrapper detection
--
-- tikzcd (and sometimes forest/pgfpicture) is routinely written inside display
-- math delimiters:  \[...\]  $$...$$  \begin{equation}...\end{equation}  etc.
-- Those delimiters are valid in the source document but fatal inside a
-- standalone wrapper because tikzcd is already a display-math object.
--
-- strip_math_wrapper(src, inner_start, inner_end)
--   Given the positions of \begin{ENV}...\end{ENV} inside `src`, looks back
--   and forward for surrounding math delimiters.  Returns:
--     outer_start, outer_end  -- expanded span including the delimiters
--     inner_src               -- just the \begin{ENV}...\end{ENV} text
--   If no wrapper is found, outer_start == inner_start, outer_end == inner_end.
--
-- Recognised wrappers (whitespace around ENV is ignored):
--   \[ ... \]
--   $$ ... $$
--   \begin{equation}  \begin{equation*}
--   \begin{align}     \begin{align*}
--   \begin{displaymath}
-- ---------------------------------------------------------------------------
local MATH_OPEN_ENVS = {
  "equation", "equation*", "align", "align*", "displaymath",
}

local function strip_math_wrapper(src, inner_start, inner_end)
  -- Look backwards from inner_start for a math opener, skipping whitespace.
  local before = src:sub(1, inner_start - 1)
  local after  = src:sub(inner_end + 1)

  -- Helper: does `before` end with `pat` (after optional whitespace)?
  local function ends_with(pat)
    -- pat is a plain string; we search for it optionally followed by spaces up to end
    local escaped = pat:gsub("([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1")
    local found = before:match(escaped .. "%s*$")
    if not found then return nil end
    local pos = before:find(escaped .. "%s*$")
    return pos
  end

  -- Helper: does `after` start with `pat` (after optional whitespace)?
  local function starts_with(pat)
    local escaped = pat:gsub("([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1")
    return after:match("^%s*" .. escaped)
  end

  local function try(open_plain, close_plain)
    local op = ends_with(open_plain)
    if not op then return nil end
    if not starts_with(close_plain) then return nil end
    -- Compute outer span
    local outer_start = op
    local close_len   = close_plain:len()
    local ws_and_close = after:match("^(%s*" ..
      close_plain:gsub("([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1") .. ")")
    local outer_end = inner_end + (ws_and_close and #ws_and_close or close_len)
    return outer_start, outer_end
  end

  -- Try \[ ... \]
  local os, oe = try("\\[", "\\]")
  if os then
    return os, oe, src:sub(inner_start, inner_end)
  end

  -- Try $$ ... $$
  os, oe = try("$$", "$$")
  if os then
    return os, oe, src:sub(inner_start, inner_end)
  end

  -- Try \begin{MATHENV} ... \end{MATHENV}
  for _, menv in ipairs(MATH_OPEN_ENVS) do
    os, oe = try("\\begin{" .. menv .. "}", "\\end{" .. menv .. "}")
    if os then
      return os, oe, src:sub(inner_start, inner_end)
    end
  end

  -- No wrapper found
  return inner_start, inner_end, src:sub(inner_start, inner_end)
end

-- Environments for which math wrappers should be stripped.
-- tikzpicture is intentionally excluded: it's sometimes legitimately placed
-- inside an equation (rare but valid via \mathpict or similar hacks).
local STRIP_MATH_FOR = {
  tikzcd    = true,
  forest    = true,
}

-- ---------------------------------------------------------------------------
-- Find the next diagram of any supported kind starting at `from`.
-- Returns: env_name, start_pos, block_end   (all three nil if none found)
-- ---------------------------------------------------------------------------
local function find_next_diagram(text, from)
  local best_start = nil
  local best_env   = nil
  local best_end   = nil

  local function update(env, s, e)
    if s and e and (not best_start or s < best_start) then
      best_start = s
      best_env   = env
      best_end   = e
    end
  end

  -- 1. Environment forms
  for _, env in ipairs(ENV_NAMES) do
    local marker = "\\begin{" .. env .. "}"
    local s = text:find(marker, from, true)
    if s then
      local e = find_env_end(text, s + #marker, env)
      update(env, s, e)
    end
  end

  -- 2. Inline macro forms: \mac  optionally-[...] mandatory-{...}
  --    Guard: the char immediately before \mac must NOT be "n" (from \begin)
  --    to avoid matching the macro name inside \begin{tikzcd}.
  for _, mac in ipairs(INLINE_MACROS) do
    local search_from = from
    while true do
      -- Pattern: backslash + mac + boundary (space, [, {)
      local pat = "\\" .. mac .. "[%s%[{]"
      local s   = text:find(pat, search_from)
      if not s then break end

      -- Reject if this is inside \begin{...}  (char before \ is "n")
      local preceding = text:sub(s - 1, s - 1)
      if preceding ~= "n" then
        local p = s + 1 + #mac  -- just after the boundary char we matched
        -- re-position to just after "\mac" (the boundary char is part of what follows)
        p = s + #mac + 1
        p = skip_optional(text, p)
        while text:sub(p, p):match("%s") do p = p + 1 end
        if text:sub(p, p) == "{" then
          local e = find_matching_brace(text, p)
          update(mac .. ":inline", s, e)
        end
      end

      search_from = s + 1
      -- Stop once we've passed the current best (no point searching further)
      if best_start and search_from > best_start then break end
    end
  end

  return best_env, best_start, best_end
end

-- ---------------------------------------------------------------------------
-- Is position `s` on a %-commented line?
-- ---------------------------------------------------------------------------
local function is_commented(text, s)
  local ls = (text:sub(1, s - 1):find("[^\n]*$")) or 1
  return text:sub(ls, s - 1):match("^%s*%%") ~= nil
end

-- ---------------------------------------------------------------------------
-- Count non-commented diagrams (for progress display)
-- ---------------------------------------------------------------------------
local function count_diagrams(src)
  local n, pos = 0, 1
  while true do
    local env, s = find_next_diagram(src, pos)
    if not env then break end
    if not is_commented(src, s) then n = n + 1 end
    pos = s + 1
  end
  return n
end

-- ---------------------------------------------------------------------------
-- Collect preamble lines relevant to diagram rendering
-- (scans only between \documentclass and \begin{document})
-- ---------------------------------------------------------------------------
local PREAMBLE_PATS = {
  "^%s*\\usepackage",
  "^%s*\\usetikzlibrary",
  "^%s*\\usepgfplotslibrary",
  "^%s*\\tikzset",
  "^%s*\\pgfplotsset",
  "^%s*\\forestset",
  "^%s*\\ctikzset",
  "^%s*\\tikzcdset",
  "^%s*\\newcommand",
  "^%s*\\renewcommand",
  "^%s*\\providecommand",
  "^%s*\\def%s",
  "^%s*\\newenvironment",
  "^%s*\\colorlet",
  "^%s*\\definecolor",
  "^%s*\\pgfdeclarelayer",
  "^%s*\\pgfsetlayers",
}

local function collect_preamble(src, up_to)
  local lines = {}
  local seen  = {}
  local doc_start = src:find("\\begin{document}", 1, true) or up_to
  local region    = src:sub(1, math.min(up_to - 1, doc_start - 1))
  for line in region:gmatch("([^\n]*)\n?") do
    for _, pat in ipairs(PREAMBLE_PATS) do
      if line:match(pat) then
        if not seen[line] then seen[line] = true; table.insert(lines, line) end
        break
      end
    end
  end
  return lines
end

-- ---------------------------------------------------------------------------
-- Build the standalone .tex wrapper for one diagram
-- ---------------------------------------------------------------------------
local function build_standalone(diagram_src, env_name, preamble_lines, theme)
  local t = theme

  -- Strip ":inline" suffix to look up requirements
  local base_env = env_name:match("^([^:]+)")
  local reqs     = ENV_REQS[base_env] or {}

  local lines = {}

  -- Documentclass: plain standalone (no [tikz] option — we load tikz explicitly
  -- so we control what gets loaded and in what order)
  table.insert(lines, "\\documentclass[border=8pt]{standalone}")

  -- Colour support (must precede tikz)
  table.insert(lines, "\\usepackage{xcolor}")

  -- Core TikZ + safe default libraries
  -- NOTE: pgfplots.groupplots is a pgfplots library, NOT a tikz library.
  --       It must be loaded via \usepgfplotslibrary, not \usetikzlibrary.
  table.insert(lines, "\\usepackage{tikz}")
  table.insert(lines, "\\usetikzlibrary{" ..
    "arrows.meta,calc,positioning,shapes,shapes.geometric," ..
    "decorations.pathmorphing,decorations.markings," ..
    "fit,matrix,patterns,backgrounds,shadows,automata,trees,bending," ..
    "intersections,through,angles,quotes" ..
    (reqs.lib and ("," .. reqs.lib) or "") ..  -- FIX: merge env-specific libs here
    "}")

  -- pgfplots (always safe to include; harmless if unused)
  table.insert(lines, "\\usepackage{pgfplots}")
  table.insert(lines, "\\pgfplotsset{compat=newest}")
  table.insert(lines, "\\usepgfplotslibrary{groupplots,fillbetween,statistics}")

  -- Math
  table.insert(lines, "\\usepackage{amsmath,amssymb}")

  -- Environment-specific package(s)
  -- NOTE: reqs.lib is now merged into \usetikzlibrary above, not emitted separately
  if reqs.pkg    then table.insert(lines, reqs.pkg)    end
  if reqs.pgflib then table.insert(lines, reqs.pgflib) end

  -- User preamble snippets scraped from the source file
  for _, line in ipairs(preamble_lines) do
    table.insert(lines, line)
  end

  table.insert(lines, "\\begin{document}")

  -- ---- Theme: page background ----
  table.insert(lines, "\\pagecolor{" .. t.bg .. "}")

  -- ---- Theme: per-environment colour overrides ----
  -- IMPORTANT: always use .append style, never .style= (which wipes internals).
  -- For tikzcd specifically, do NOT touch \tikzset{every picture} — tikzcd
  -- renders via an internal tikzpicture and inheriting draw= corrupts arrows.

  if base_env == "tikzcd" or env_name == "tikzcd:inline" then
    -- FIX: was .style= (wiped tikzcd internals). Must be .append style=
    -- FIX: do NOT add \tikzset{every picture} for tikzcd — it corrupts the
    --      internal matrix picture that tikzcd uses to draw arrows.
    table.insert(lines, string.format(
      "\\tikzcdset{every diagram/.append style={draw=%s,text=%s}}", t.draw, t.text))
    -- Set the text colour globally so node labels inherit it without touching draw
    table.insert(lines, string.format("\\color{%s}", t.text))

  elseif base_env == "axis" or base_env == "groupplot" then
    table.insert(lines, string.format(
      "\\pgfplotsset{every axis/.append style={" ..
        "axis line style={color=%s}," ..
        "tick style={color=%s}," ..
        "label style={color=%s}," ..
        "title style={color=%s}," ..
        "legend style={draw=%s,text=%s}" ..
      "}}", t.draw, t.draw, t.text, t.text, t.draw, t.text))
    table.insert(lines, string.format(
      "\\tikzset{every picture/.append style={draw=%s,text=%s}}", t.draw, t.text))

  elseif base_env == "circuitikz" then
    table.insert(lines, string.format("\\ctikzset{color=%s}", t.draw))
    table.insert(lines, string.format(
      "\\tikzset{every picture/.append style={draw=%s,text=%s}}", t.draw, t.text))

  elseif base_env == "forest" then
    table.insert(lines, string.format(
      "\\forestset{default preamble={draw=%s,text=%s}}", t.draw, t.text))
    table.insert(lines, string.format(
      "\\tikzset{every picture/.append style={draw=%s,text=%s}}", t.draw, t.text))

  else
    -- Generic fallback for tikzpicture, pgfpicture, scope, feynman, etc.
    table.insert(lines, string.format(
      "\\tikzset{every picture/.append style={draw=%s,text=%s}}", t.draw, t.text))
  end

  -- The diagram source itself
  table.insert(lines, diagram_src)

  table.insert(lines, "\\end{document}")
  return table.concat(lines, "\n") .. "\n"
end

-- ---------------------------------------------------------------------------
-- PDF → SVG
-- ---------------------------------------------------------------------------
local function pdf_to_svg(pdf_path, svg_path, converter)
  local cmd
  if converter == "pdf2svg" then
    cmd = string.format("pdf2svg %q %q", pdf_path, svg_path)
  elseif converter == "pdftocairo" then
    -- For single-page PDFs (all our standalones), pdftocairo writes directly
    -- to the given output path when it doesn't end in a directory separator.
    cmd = string.format("pdftocairo -svg %q %q", pdf_path, svg_path)
  else
    -- Inkscape >= 1.0
    cmd = string.format("inkscape --export-type=svg --export-filename=%q %q",
                        svg_path, pdf_path)
  end
  return shell(cmd)
end

-- ---------------------------------------------------------------------------
-- Main
-- ---------------------------------------------------------------------------
local function main()
  local input_path    = arg[1]
  local output_path   = arg[2]
  local save_dir      = arg[3] or "media"
  local ref_prefix    = arg[4] or save_dir
  local resource_path = arg[5] or save_dir
  local theme_name    = arg[6] or "light"

  if not input_path or not output_path then
    io.stderr:write(
      "Usage: lua preprocess_tikz.lua input.tex output.tex"
      .. " [save_dir [ref_prefix [pandoc_resource_path [theme]]]]\n"
      .. "  theme: light (default) | dark\n\n"
      .. "Supported environments:\n"
    )
    for _, e in ipairs(ENV_NAMES) do io.stderr:write("  " .. e .. "\n") end
    io.stderr:write("Inline macros: \\tikz  \\tikzcd  \\forest\n")
    os.exit(1)
  end

  local theme = THEMES[theme_name]
  if not theme then
    local valid = {}
    for k in pairs(THEMES) do table.insert(valid, k) end
    table.sort(valid)
    io.stderr:write("ERROR: unknown theme '" .. theme_name
      .. "'. Valid: " .. table.concat(valid, ", ") .. "\n")
    os.exit(1)
  end

  local latex_engine = detect_latex()
  if not latex_engine then
    io.stderr:write("ERROR: no LaTeX engine found (tried lualatex, pdflatex)\n")
    os.exit(1)
  end

  local pdf2svg_tool = detect_pdf2svg()
  if not pdf2svg_tool then
    io.stderr:write("ERROR: no PDF->SVG converter found (tried pdf2svg, inkscape)\n")
    os.exit(1)
  end

  io.stderr:write(string.format("Using: %s + %s\n", latex_engine, pdf2svg_tool))

  ref_prefix = normalise_prefix(ref_prefix)
  os.execute("mkdir -p " .. save_dir)
  os.execute("mkdir -p _tikz_tmp")

  local src       = read_file(input_path)
  local total     = count_diagrams(src)
  local out       = {}
  local pos       = 1
  local fig_count = 0

  local file_prefix = (splitext(basename(input_path)))

  while true do
    local env_name, start_idx, block_end = find_next_diagram(src, pos)
    if not env_name then
      table.insert(out, src:sub(pos))
      break
    end

    -- Skip commented-out blocks
    if is_commented(src, start_idx) then
      table.insert(out, src:sub(pos, block_end))
      pos = block_end + 1
      goto continue
    end

    -- For environments that must not be inside math mode, detect and consume
    -- any surrounding \[...\] / $$...$$ / \begin{equation}...\end{equation}
    -- wrappers so they are removed from both the output file and the wrapper.
    local base_env_name = env_name:match("^([^:]+)")
    if STRIP_MATH_FOR[base_env_name] then
      local os, oe, _ = strip_math_wrapper(src, start_idx, block_end)
      start_idx  = os
      block_end  = oe
    end

    -- Passthrough everything before this diagram
    table.insert(out, src:sub(pos, start_idx - 1))

    fig_count = fig_count + 1
    local env_slug     = env_name:gsub("[^%w]", "_")
    local fig_name     = string.format("%s_%s%d", file_prefix, env_slug, fig_count)
    local tmp_tex      = "_tikz_tmp/" .. fig_name .. ".tex"
    local tmp_pdf      = "_tikz_tmp/" .. fig_name .. ".pdf"
    local svg_file     = fig_name .. ".svg"
    local svg_save     = save_dir  .. "/" .. svg_file
    local svg_ref      = ref_prefix .. svg_file

    -- diagram_src: just the inner \begin{ENV}...\end{ENV}, math wrapper stripped
    local inner_start, inner_end
    if STRIP_MATH_FOR[base_env_name] then
      -- find_next_diagram already pinned the inner env; re-find it from start_idx
      -- by scanning for the first \begin{ENV} at or after start_idx
      local marker = "\\begin{" .. base_env_name .. "}"
      inner_start  = src:find(marker, start_idx, true)
      local inner_marker_end = inner_start + #marker - 1
      inner_end    = find_env_end(src, inner_marker_end + 1, base_env_name)
      if not inner_start or not inner_end then
        -- fallback: use full span
        inner_start = start_idx
        inner_end   = block_end
      end
    else
      inner_start = start_idx
      inner_end   = block_end
    end
    local diagram_src    = src:sub(inner_start, inner_end)
    local preamble_lines = collect_preamble(src, start_idx)
    local wrapper        = build_standalone(diagram_src, env_name, preamble_lines, theme)

    write_file(tmp_tex, wrapper)

    io.stderr:write(string.format("[%2d/%d] %-42s ... ", fig_count, total, fig_name))
    io.stderr:flush()

    -- Compile .tex -> .pdf
    local cmd = string.format(
      "%s -interaction=nonstopmode -halt-on-error -output-directory=%q %q",
      latex_engine, "_tikz_tmp", tmp_tex)
    local ok, result = shell(cmd)

    if not ok then
      io.stderr:write("FAILED (latex)\n")
      -- Print the first error line for quick diagnosis
      for line in result:gmatch("[^\n]+") do
        if line:match("^!") then
          io.stderr:write("  " .. line .. "\n")
          break
        end
      end
      table.insert(out, diagram_src)
      pos = block_end + 1
      goto continue
    end

    -- Convert .pdf -> .svg
    local sv_ok, sv_out = pdf_to_svg(tmp_pdf, svg_save, pdf2svg_tool)
    if not sv_ok then
      io.stderr:write("FAILED (pdf->svg)\n" .. sv_out .. "\n")
      table.insert(out, diagram_src)
      pos = block_end + 1
      goto continue
    end

    io.stderr:write("ok\n")
    table.insert(out, string.format("\\includegraphics{%s}", svg_ref))

    pos = block_end + 1
    ::continue::
  end

  write_file(output_path, table.concat(out))

  io.stderr:write(string.format(
    "\nDone. %d diagram(s) processed.\n"
    .. "  Output           : %s\n"
    .. "  SVGs             : %s/\n"
    .. "  \\includegraphics : %s<name>.svg\n"
    .. "  Theme            : %s\n",
    fig_count, output_path, save_dir, ref_prefix, theme_name))

  io.stderr:write(string.format(
    "\nSuggested pandoc command:\n  pandoc %q -f latex -t html --resource-path %q -o out.html\n",
    output_path, resource_path))
end

main()

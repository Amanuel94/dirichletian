-- A script to build static content in static/content
-- - dependencies
--       1. lua-path
--       2. lyaml

local path = require 'path'
local lyaml = require 'lyaml'

local STATIC_FILES_DIR = "static/"
local CONTENT_SRC_ROOT_DIR = "static/content/"
local CONTENT_DEST_ROOT_DIR = "public/content/"
local META_DIR_NAME=  "meta"
local SUPPORTED_FROM_EXTENSIONS = {"org", "typ", "tex"}


function filter(list, cb)
   res = {}
   for k, v in ipairs(list) do
      if cb(v) then
         table.insert(res, v)
      end
   end
   return res
end

function map(list, cb)
   res = {}
   for k, v in ipairs(list) do
      table.insert(res, cb(v))
   end
   return res
end


function getDefaults(filetype, meta, paginated)
   if 1 ~= #filter(SUPPORTED_FROM_EXTENSIONS, function(x) return filetype == x end) then
      return nil
   end
   defaults_dir = path.join(STATIC_FILES_DIR, "defaults")
   defaults_filename = "%s_%s_defaults.yaml"
   prefix = filetype
   if (filetype == "tex" or filetype == "typ") then
      if paginated then
         prefix = prefix .. "_paginated"
      else
         prefix = prefix .. "_single"
      end
   end
   defaults_filename =  string.format(defaults_filename, prefix, meta and "meta" or "body") 
   return path.join(defaults_dir, defaults_filename)
end

function getmetadata(content_path, ext)
   if ext ~= 'tex' and ext ~= 'typ' then
      return nil
   end

   dir, basename = path.splitpath(content_path)
   filename, _ = path.splitext(basename) 
   metafile_path = path.join(dir, META_DIR_NAME, filename .. ".yaml")
   if not path.isfile(metafile_path) then
      return nil
   end
   local f = io.open(metafile_path, "r") 
   metadata = lyaml.load(f:read("a"))
   f:close()
   return metadata
end

function main(args)
   local opts = {
      delay = true;
      recurse = true;
      skipdirs = true;
   }

   for fullpath in path.each(CONTENT_SRC_ROOT_DIR, "f", opts) do 
      s = path.extension(fullpath) -- returns `.ext`
      ext = string.sub(s, 2, #s) --  remove the '.' from `.ext`

      metadata = getmetadata(fullpath, ext)
      defaults_filename = getDefaults(
         ext,
         false,
         metadata and metadata.paginate
      )
   end
end

main()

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
local INDEX_META_FILENAME = "index_meta.yaml"
local SUPPORTED_FROM_EXTENSIONS = {"org", "typ", "tex"}
local LOG_LVLS = {"info", "warn", "error"}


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

function log(msg, lvl)
   if #filter(LOG_LVLS, function(x) return x == lvl end) ~= 1 then
      return nil
   end
   prefix = string.upper(lvl)
   msg = string.format("[%s] - %s - %s", prefix, os.date(), msg)
   print(msg)
end


function extisdefined(ext)
   return #filter(SUPPORTED_FROM_EXTENSIONS, function(x) return x == ext end) == 1
end


function getdefaults(filetype, meta, paginated)
   defaults_dir = path.join(STATIC_FILES_DIR, "defaults")
   defaults_filename = "%s_%s_defaults.yaml"
   prefix = filetype
   if not meta and (filetype == "tex" or filetype == "typ") then
      if paginated then
         prefix = prefix .. "_paginated"
      else
         prefix = prefix .. "_single"
      end
   end
   defaults_filename =  string.format(defaults_filename, prefix, meta and "meta" or "body") 
   return path.join(defaults_dir, defaults_filename)
end

function getmetafilepath(content_path, ext)
   if ext ~= 'tex' and ext ~= 'typ' then
      return nil
   end

   dir, basename = path.splitpath(content_path)
   filename, _ = path.splitext(basename) 
   metafile_path = path.join(dir, META_DIR_NAME, filename .. ".yaml")
   return metafile_path
end

function getmetadata(metafile_path)
   if not metafile_path or not path.isfile(metafile_path) then
      return nil
   end
   local f = io.open(metafile_path, "r") 
   metadata = lyaml.load(f:read("a"))
   f:close()
   return metadata
end

function getrelativedir(fullpath)
   cwd = path.join(path.currentdir(), CONTENT_SRC_ROOT_DIR)
   dir_relative = string.sub(dir, #cwd+1)
   return dir_relative
end

function outputname(fullpath, paginate)
   dir, basename = path.split(fullpath)
   filename, _ = path.splitext(basename)
   dir_relative = getrelativedir(fullpath)
   if not paginate then
      filename = filename .. ".html" 
   end
   return path.join(path.currentdir(), CONTENT_DEST_ROOT_DIR, dir_relative, filename)
end


function build(fullpath, output_filename, defaults_filename)
   cmd = ""
   cmd = cmd .. "pandoc"
   if defaults_filename then
      cmd = cmd .. " --defaults " .. defaults_filename
   end

   cmd = cmd .. " -o " .. output_filename
   cmd = cmd .. " -i " .. fullpath
   log("Executing " .. cmd, "info")

   if path.exists(output_filename) and path.isdir(output_filename) then
      path.each(output_filename .. "/*", function(P, mode)
         if mode == 'directory' then
         path.rmdir(P)
         else
         path.remove(P)
         end
      end,{
         param = "fm";   
         delay = true;   
         recurse = true; 
         reverse = true; 
      })
   end
   path.rmdir(output_filename)

   res, _ = os.execute(cmd)
   return res
end

function reset_index_meta()
   content_dest_root = path.join(path.currentdir(), CONTENT_DEST_ROOT_DIR)
   log("Resetting index files ...", "info")

   path.each(
      content_dest_root .. "*",
      function(filepath)
         _, basename = path.split(filepath)
         if basename == INDEX_META_FILENAME then
            path.remove(filepath)
         end
      end,
      {
         param = "f";  
         delay = true;   
         recurse = true; 
         reverse = true; 
      }
   )
end

function build_index_meta(fullpath, metafile_path, meta_defaults_filename)

   dir, basename = path.split(fullpath)
   dir_relative = getrelativedir(fullpath)
   index_file = path.join(path.currentdir(), CONTENT_DEST_ROOT_DIR, dir_relative, INDEX_META_FILENAME)
   cmd = "pandoc"
   cmd = string.format(" %s --defaults %s", cmd, meta_defaults_filename)
   if metafile_path and path.exists(metafile_path) then
      cmd = string.format(" %s --metadata-file %s", cmd, metafile_path)
   end
   cmd = string.format(" %s -i %s", cmd, fullpath)
   cmd = string.format(" %s >> %s", cmd, index_file)

   res, err = os.execute(cmd)
   return res
end

function main(args)
   local opts = {
      delay = true;
      recurse = true;
      skipdirs = true;
   }

   ok_count = 0
   not_ok_count = 0
   reset_index_meta()
   for fullpath in path.each(CONTENT_SRC_ROOT_DIR, "f", opts) do 
      s = path.extension(fullpath) -- returns `.ext`
      ext = string.sub(s, 2, #s) --  removes the '.' from `.ext`
      if extisdefined(ext) then

         -- build content from 
         metafile_path = getmetafilepath(fullpath, ext) 
         metadata = getmetadata(metafile_path)
         defaults_filename = getdefaults(
            ext,
            false,
            metadata and metadata.paginate
         )

         output_filename = outputname(fullpath, metadata and metadata.paginate)
         if build(fullpath, output_filename, defaults_filename) then
            log(string.format("Successfully build content for %s using %s", fullpath, defaults_filename), "info")

            -- index content using front matter
            log("Indexing meta for " .. fullpath, "info")
            meta_defaults_filename = getdefaults(
               ext,
               true,
               false
            )
            if build_index_meta(fullpath, metafile_path, meta_defaults_filename) then
               log(string.format("Successfully indexed content for %s using %s", metafile_path, meta_defaults_filename), "info")
            else
               log(string.format("Failed to index content for %s", fullpath), "warn")
            end
            ok_count = ok_count + 1
         else
            log(string.format("Failed to build content for %s", fullpath), "error")
            not_ok_count = not_ok_count + 1
         end
      end
   end
   log(string.format("Built %s contents", ok_count), "info")
end
main()

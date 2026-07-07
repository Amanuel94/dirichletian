-- A script to build static content in static/content
-- - dependencies
--       1. lua-path
--       2. lyaml
--       3. cffi-lua

local path = require 'path'
local lyaml = require 'lyaml'

local STATIC_FILES_DIR = "static/"
local IGNORE_DIR = "ignore"
local CONTENT_SRC_ROOT_DIR = "static/content/"
local CONTENT_DEST_ROOT_DIR = "public/content/"
local TOC_DIR_NAME = "toc"
local TOC_TEMPLATE_PATH = "static/templates/table-of-content.html"
local META_DIR_NAME=  "meta"
local OPTS_DIR_NAME=  "options"
local INDEX_META_FILENAME = "index_meta.yaml"
local SUPPORTED_FROM_EXTENSIONS = {"org", "typ", "tex"}
local LOG_LVLS = {"info", "warn", "error"}
local POPEN_READ_BUFFER_SIZE = 256
local RUNINFO_PATH = "static/content/runinfo.yaml"

-- https://gist.github.com/max1220/c19ccd4d90ed32d41b879eba727cbcbd
-- used cffi instead of the original luajit ffi and made file_close return whatever
-- the ffi pclose return
-- ------------------------------------------------------------------------------------------
-- Implements a basic binding for popen that allows non-blocking reads
-- returned "file" table only supports :read(with an optional size argument, no mode etc.) and :close
local function non_blocking_popen(cmd, read_buffer_size)
	local ffi = require("cffi")

	-- C functions that we need
	ffi.cdef([[
		void* popen(const char* cmd, const char* mode);
		int pclose(void* stream);
		int fileno(void* stream);
		int fcntl(int fd, int cmd, int arg);
		int *__errno_location ();
		ssize_t read(int fd, void* buf, size_t count);
	]])
	
	-- you can compile a simple C programm to find these values(Or look in the headers)
	local F_SETFL = 4
	local O_NONBLOCK = 2048
	local EAGAIN = 11
	
	-- this "array" holds the errno variable
	local _errno = ffi.C.__errno_location()

	-- the buffer for reading from the process
	local read_buffer_size = tonumber(read_buffer_size) or 2048
	local read_buffer = ffi.new('uint8_t[?]',read_buffer_size)

	-- get a FILE* for our command
	local file = assert(ffi.C.popen(cmd, "r"))
	
	-- turn the FILE* to a fd(int) for fcntl
	local fd = ffi.C.fileno(file)
	
	-- set non-blocking mode for read
	assert(ffi.C.fcntl(fd, F_SETFL, O_NONBLOCK)==0, "fcntl failed")

	-- close the process, prevent reading, allow garbage colletion
	function file_close(self)
		local res = ffi.C.pclose(file)
		self.read_buffer = nil
		read_buffer = nil
		self.read = function() return nil, "closed" end
      return res
	end

	-- read up to size bytes from the process. Returns data(string) and number of bytes read if successfull,
	-- nil, "EAGAIN" if there is no data aviable, and
	-- nil, "closed" if the process has ended
	local read = ffi.C.read
	function file_read(self, size)
		local _size = math.min(read_buffer_size, size)
		while true do
			local nbytes = read(fd,read_buffer,_size)
			if nbytes > 0 then
				local data = ffi.string(read_buffer, nbytes)
				return data, nbytes
			elseif (nbytes == -1) and (_errno[0] == EAGAIN) then
				return nil, "EAGAIN"
			else
				file_close(self)
				return nil, "closed"
			end
		end
	end

	return {
		_fd = fd,
		_file = file,
		_read_buffer = read_buffer,
		_read_buffer_size = read_buffer_size,
		read = file_read,
		close = file_close
	}
end
-- ------------------------------------------------------------------------------------------ 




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
   if ext == nil then
      return false
   end
   return #filter(SUPPORTED_FROM_EXTENSIONS, function(x) return x == ext or "."..x == ext end) == 1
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


function getoptsfilepath(content_path, ext)
   dir, basename = path.splitpath(content_path)
   filename, _ = path.splitext(basename) 
   optsfile_path = path.join(dir, OPTS_DIR_NAME, filename .. ".yaml")
   return optsfile_path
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

function parseopts(optsfilepath)
   if not optsfilepath or not path.isfile(optsfilepath) then
      return nil
   end
   local f = io.open(optsfilepath, "r") 
   opts = lyaml.load(f:read("a"))
   f:close()
   return opts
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


function tocfilename(fullpath)
   dir, basename = path.split(fullpath)
   filename, _ = path.splitext(basename)
   dir_relative = getrelativedir(fullpath)
   return path.join(path.currentdir(), CONTENT_DEST_ROOT_DIR, dir_relative, TOC_DIR_NAME, filename)
end

function build(fullpath, output_filename, defaults_filename, opts_filepath)
   cmd = ""
   cmd = cmd .. "pandoc"
   if defaults_filename then
      cmd = cmd .. " --defaults " .. defaults_filename
   end
   if path.exists(opts_filepath) then
      cmd = cmd .. " --defaults " .. opts_filepath
   end

   cmd = cmd .. " -o " .. output_filename
   cmd = cmd .. " -i " .. fullpath
   cmd = cmd .. " --quiet"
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

   handle = non_blocking_popen(cmd, POPEN_READ_BUFFER_SIZE)
   return handle
end

function getindexfile(top_dir)
   return path.join(path.currentdir(), CONTENT_DEST_ROOT_DIR, top_dir, INDEX_META_FILENAME)
end

function detectnewcontent(top_dir)
   indexfile = getindexfile(top_dir) 
   if not path.exists(indexfile) then
      return true
   end
   local f = io.open(indexfile, "r") 
   metadata = lyaml.load(f:read("a"))
   f:close()

   local n_indexed_content = #metadata

   content_path =  path.join(path.currentdir(), CONTENT_SRC_ROOT_DIR, top_dir, "*")
   local n_total_content = 0
   path.each(content_path, "f",
             function(fullpath)
                _, ext = path.splitext(fullpath)
                if not extisdefined(ext) then
                   return
                end
                n_total_content = n_total_content + 1;
             end, {
      delay = true;
      recurse = false;
      skipdirs = true;
   })
   return n_total_content > n_indexed_content
end

function reset_index_meta(top_dir)
   -- resetting index meta removes the indeX_meta.yaml file and recreatees it
   -- this is important when a new meta data is created or an exisiting edited.

   filepath = getindexfile(top_dir) 
   if path.exists(filepath) then
      path.remove(filepath)
      log("Resetted index meta file " .. filepath, "info")
   end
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

   handle = non_blocking_popen(cmd, POPEN_READ_BUFFER_SIZE)
   return handle 
end

function build_toc(fullpath, toc_filename, defaults_filename)
   cmd = ""
   cmd = cmd .. "pandoc"
   if defaults_filename then
      cmd = cmd .. " --defaults " .. defaults_filename
   end

   cmd = string.format("%s --template %s", cmd, TOC_TEMPLATE_PATH)

   cmd = cmd .. " -o " .. toc_filename .. ".html"
   cmd = cmd .. " -i " .. fullpath
   log("Executing " .. cmd, "info")

   if path.exists(toc_filename) and path.isdir(toc_filename) then
      path.each(toc_filename .. "/*", function(P, mode)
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
   path.rmdir(toc_filename)

   handle = non_blocking_popen(cmd, POPEN_READ_BUFFER_SIZE)
   return handle
end

function main(args)
   local opts = {
      delay = true;
      recurse = true;
      skipdirs = true;
   }

   -- rebuild the whole thing if
   --  1. ---force is passed
   --  2. new content is created after lasttime index_meta.yaml is updated 
   rebuild = false
   if #args >= 1 then
      rebuild = (args[1] == "--force")
   end

   ok_count = 0
   not_ok_count = 0
   local content_handles = {}
   local meta_handles = {}
   local toc_handles = {}
   local bytopdir = {}

   for fullpath in path.each(CONTENT_SRC_ROOT_DIR, "f", opts) do
      relative_path = fullpath:sub(#path.fullpath(CONTENT_SRC_ROOT_DIR) + 1)
      top_dir = path.root(relative_path)
      if bytopdir[top_dir] == nil then
         bytopdir[top_dir] = {}
      end
      table.insert(bytopdir[top_dir], fullpath)
   end
   for top_dir, fullpaths in pairs(bytopdir) do
      local reindex = rebuild or detectnewcontent(top_dir)
      if reindex then
         reset_index_meta(top_dir)
      end
      for _, fullpath in pairs(fullpaths) do
         dirname = path.dirname(fullpath)
         _, parent = path.split(dirname)
         if parent ~= IGNORE_DIR then
            local s = path.extension(fullpath)
            local ext = string.sub(s, 2, #s)
            if extisdefined(ext) then
               local metafile_path = getmetafilepath(fullpath, ext)
               local optsfile_path = getoptsfilepath(fullpath, ext)
               local metadata = getmetadata(metafile_path)
               local defaults_filename = getdefaults(
                  ext,
                  false,
                  metadata and metadata.paginate
               )
               local output_filename = outputname(fullpath, metadata and metadata.paginate)
               -- if content needs to reindexed or there is an update on the content, rebuild
               -- only content needs to be reindexed, put the popen handles for reindexing
               if reindex then
                  local res = build(fullpath, output_filename, defaults_filename, optsfile_path)
                  table.insert(content_handles, {res, fullpath, defaults_filename, metafile_path, ext})
               else
                  last_content_src_update = path.mtime(fullpath)
                  last_content_dest_update = path.mtime(output_filename)
                  rewrite = (last_content_src_update > last_content_dest_update)
                  if rewrite then
                     local res = build(fullpath, output_filename, defaults_filename, optsfile_path)
                     ok_count =  ok_count + 1
                     -- TODO: parrallelize this
                     res:close()
                  end
               end
            end
         end
      end
   end

   for _, v in ipairs(content_handles) do
      local handle, fullpath, defaults_filename, metafile_path, ext = table.unpack(v)
      local res = handle:close()
      if res == 0 then
         log(string.format("Successfully rebuilt content for %s using %s", fullpath, defaults_filename), "info")
         log("Indexing meta for " .. fullpath, "info")
         local meta_defaults_filename = getdefaults(ext, true, false)
         local meta_res = build_index_meta(fullpath, metafile_path, meta_defaults_filename)
         table.insert(meta_handles, {meta_res, fullpath, metafile_path, meta_defaults_filename, defaults_filename, ext})
         ok_count = ok_count + 1
      else
         log(string.format("Failed to rebuild content for %s", fullpath), "error")
         not_ok_count = not_ok_count + 1
      end
   end

   for _, v in ipairs(meta_handles) do
      local handle, fullpath, metafile_path, meta_defaults_filename, defaults_filename, ext = table.unpack(v)
      local meta_res = handle:close()
      if meta_res == 0 then
         log(string.format("Successfully indexed content for %s using %s", metafile_path, meta_defaults_filename), "info")
      else
         log(string.format("Failed to index content for %s", fullpath), "warn")
      end

      local optsfilepath = getoptsfilepath(fullpath, ext)
      local opts = parseopts(optsfilepath)
      if opts and opts.toc then
         log("Creating table of contents for " .. fullpath, "info")
         local toc_filename = tocfilename(fullpath)
         local toc_res = build_toc(fullpath, toc_filename, defaults_filename)
         table.insert(toc_handles, {toc_res, fullpath})
      end
   end

   for _, v in ipairs(toc_handles) do
      local handle, fullpath = table.unpack(v)
      local toc_res = handle:close()
      if toc_res == 0 then
         log(string.format("Successfully created table of content for %s", fullpath), "info")
      else
         log(string.format("Failed to create table of content for %s", fullpath), "warn")
      end
   end

   log("Closed all handles", "info")
   log(string.format("Built %s contents", ok_count), "info")
end
main(arg)

function Math (elem)
   -- In dark backgrounds the content is not readable unless
   -- a light background is used for just math mode which doesn't
   -- look as nice. This line prepends \color{white} to render white
   -- text visible in dark backgrounds.
   -- TODO: configure from metafile
   elem.text = "\\color{white}" .. elem.text
   return elem
end

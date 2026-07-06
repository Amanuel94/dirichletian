#!/usr/bin/env sh
# lua preprocess_typst.lua input.typ output.typ [save_dir [ref_prefix [pandoc_resource_path]]]
# lua preprocess_typst.lua doc.typ doc_out.typ public/img /img public/img
if [ -z "${1:-}" ]; then
  echo "Usage: $0 <INPUT_PATH>"
  echo "  e.g. $0 static/content/notes/ignore/serg-lang-algebra-notes.tex"
  exit 1
fi
INPUT_PATH="$1"
SAVE_DIR="public/img/"
REF_PRFIX="/img"
PANDOC_RESOURCE_PATH="public/img/"
THEME="dark"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

case "$INPUT_PATH" in
  *.typ)
    SCRIPT_PATH="$SCRIPT_DIR/preprocessor-typst.lua"
    ;;
  *)
    SCRIPT_PATH="$SCRIPT_DIR/preprocessor-tex.lua"
    ;;
esac

if [ ! -f "$SCRIPT_PATH" ]; then
  echo "Error: could not find preprocessor script at $SCRIPT_PATH"
  exit 1
fi
OUTPUT_PATH="$(printf '%s' "$INPUT_PATH" | sed 's|/ignore/|/|')"
if [ "$OUTPUT_PATH" = "$INPUT_PATH" ]; then
  echo "Warning: INPUT_PATH does not contain an 'ignore/' segment;"
  echo "OUTPUT_PATH would overwrite INPUT_PATH. Aborting."
  exit 1
fi
mkdir -p "$(dirname "$OUTPUT_PATH")"
echo "SCRIPT_PATH:  $SCRIPT_PATH"
echo "INPUT_PATH:   $INPUT_PATH"
echo "OUTPUT_PATH:  $OUTPUT_PATH"
lua "$SCRIPT_PATH" "$INPUT_PATH" "$OUTPUT_PATH" "$SAVE_DIR" "$REF_PRFIX" "$PANDOC_RESOURCE_PATH" "$THEME"

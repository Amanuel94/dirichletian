#!/usr/bin/env sh
# lua preprocess_typst.lua input.typ output.typ [save_dir [ref_prefix [pandoc_resource_path]]]
# lua preprocess_typst.lua doc.typ doc_out.typ public/img /img public/img

CONTENT_PATH="static/content/projects/";
SCRIPT_PATH=$CONTENT_PATH"preprocessor-typst.lua";
INPUT_PATH=$CONTENT_PATH"ignore/hilbert-wu-notes-raw.typ";
OUTPUT_NAME="hilbert-wu-notes.typ";
OUTPUT_PATH=$CONTENT_PATH$OUTPUT_NAME;
SAVE_DIR="public/img";
REF_PRFIX="/img"
PANDOC_RESOURCE_PATH="public/img"
THEME="dark"

lua $SCRIPT_PATH $INPUT_PATH $OUTPUT_PATH $SAVE_DIR $REF_PRFIX $PANDOC_RESOURCE_PATH $THEME;

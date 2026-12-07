file(RELATIVE_PATH _rtl_tags_source_dir "${CMAKE_CURRENT_SOURCE_DIR}" "${SRC_DIR}")

add_custom_target(ctags_rebuild
    COMMAND ctags
    -f "${CMAKE_CURRENT_SOURCE_DIR}/tags"
    -R
    --fields=+nKz
    --languages=SystemVerilog
    --output-format=e-ctags
    --tag-relative=no
    "${_rtl_tags_source_dir}"
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
    COMMENT "Rebuilding SystemVerilog ctags"
    VERBATIM
)
unset(_rtl_tags_source_dir)

add_custom_target(lint
    COMMAND verilator
    -Wall --lint-only --sv --Wno-fatal --Wno-DECLFILENAME
    --top-module "${RTL_PRODUCT_TOP_MODULE}"
    ${RTL_SOURCES}
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
    COMMENT "Running Verilator lint on ${RTL_PRODUCT_TOP_MODULE} RTL sources"
    VERBATIM
)

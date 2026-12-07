# MIT License
#
# Copyright (c) 2024 Rovshan Rustamov
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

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

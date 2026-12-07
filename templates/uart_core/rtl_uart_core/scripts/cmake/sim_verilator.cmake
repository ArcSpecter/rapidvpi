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

set(VERILATOR_TOP_MODULE "${RTL_TOP_MODULE}")

set(VERILATOR_SIM_DIR "${CMAKE_CURRENT_BINARY_DIR}/verilator")
set(VERILATOR_OBJ_DIR "${VERILATOR_SIM_DIR}/${RTL_PROFILE}/obj_dir")
set(VERILATOR_EXE_NAME "sim_verilator")
set(VERILATOR_EXE "${VERILATOR_OBJ_DIR}/${VERILATOR_EXE_NAME}")

set(VERILATOR_VPI_MODULE_DIR
    "${CMAKE_CURRENT_SOURCE_DIR}/../${VIP_DESIGN_NAME}/cmake-build-verilator"
)
set(VERILATOR_VPI_MODULE_NAME
    "${VERILATOR_VPI_MODULE_DIR}/lib${VIP_DESIGN_NAME}.so"
)
set(_verilator_compile_jobs "${VERILATOR_JOBS}")
if(RTL_REGRESSION_CHILD STREQUAL "verilator")
    set(VERILATOR_VPI_MODULE_NAME "${RTL_REGRESSION_VIP_LIBRARY}")
    set(_verilator_compile_jobs "${REGRESSION_COMPILE_JOBS}")
    set(_verilator_compile_stage ${RTL_REGRESSION_BUILD_COMMAND})
    set(_verilator_sim_stage ${RTL_REGRESSION_SIM_COMMAND})
endif()

set(VERILATOR_SIM_SOURCES
    ${VERILATOR_DEP_SOURCES}
    ${RTL_SOURCES}
    "${SIM_WRAPPER_SOURCE}"
)

set(VERILATOR_OPTIONS
    --binary
    --vpi
    --top-module "${VERILATOR_TOP_MODULE}"
    --threads ${VERILATOR_THREADS}
    -j ${_verilator_compile_jobs}
    --public-flat-rw
    -Wno-fatal
    --timescale 1ns/1ps
    --default-language 1800-2012
    +1800-2012ext+sv
    --Mdir "${VERILATOR_OBJ_DIR}"
    -o "${VERILATOR_EXE_NAME}"
)

add_custom_target(sim_verilator_compile
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${VERILATOR_OBJ_DIR}"
    COMMAND verilator --version
    COMMAND ${_verilator_compile_stage} verilator ${VERILATOR_OPTIONS} ${VERILATOR_PROFILE_OPTIONS} ${VERILATOR_SIM_SOURCES}
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
    COMMENT "Building ${VERILATOR_TOP_MODULE} with Verilator VPI support (profile ${RTL_PROFILE})"
    USES_TERMINAL
    VERBATIM
)

add_custom_target(sim_verilator_run
    COMMAND "${CMAKE_COMMAND}" -E echo "Using Verilator VPI plugin: ${VERILATOR_VPI_MODULE_NAME}"
    COMMAND bash -c
    "test -f \"$1\" || { echo \"ERROR: Verilator VIP plugin missing: $1. Build the matching $2 Verilator plugin first.\"; exit 1; }"
    _ "${VERILATOR_VPI_MODULE_NAME}" "${VIP_DESIGN_NAME}"
    COMMAND bash -c
    "test -x \"$1\" || { echo \"ERROR: Verilator executable missing: $1\"; exit 1; }"
    _ "${VERILATOR_EXE}"
    COMMAND ${_verilator_sim_stage} "${VERILATOR_EXE}" "+verilator+vpi+${VERILATOR_VPI_MODULE_NAME}"
    WORKING_DIRECTORY "${VERILATOR_SIM_DIR}"
    DEPENDS sim_verilator_compile
    COMMENT "Running ${VERILATOR_TOP_MODULE} with Verilator and RapidVPI (profile ${RTL_PROFILE})"
    USES_TERMINAL
    VERBATIM
)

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

include_guard(GLOBAL)

function(vip_configure_vpi target)
    set(VIP_VPI_FLAVOR "EXISTING" CACHE STRING "VPI build flavor: EXISTING or VERILATOR")
    set_property(CACHE VIP_VPI_FLAVOR PROPERTY STRINGS EXISTING VERILATOR)

    if (NOT VIP_VPI_FLAVOR STREQUAL "EXISTING" AND NOT VIP_VPI_FLAVOR STREQUAL "VERILATOR")
        message(FATAL_ERROR
                "Unsupported VIP_VPI_FLAVOR='${VIP_VPI_FLAVOR}'; expected EXISTING or VERILATOR.")
    endif ()

    set(existing_vpi_include_dir "$ENV{VPI_INCLUDE_DIR}")
    if (VIP_VPI_FLAVOR STREQUAL "VERILATOR")
        find_program(VERILATOR_EXECUTABLE NAMES verilator REQUIRED)

        execute_process(
                COMMAND "${VERILATOR_EXECUTABLE}" --getenv VERILATOR_ROOT
                RESULT_VARIABLE _verilator_getenv_result
                OUTPUT_VARIABLE VERILATOR_ROOT
                OUTPUT_STRIP_TRAILING_WHITESPACE
                ERROR_QUIET)

        if (NOT _verilator_getenv_result EQUAL 0 OR
                NOT EXISTS "${VERILATOR_ROOT}/include/vltstd/vpi_user.h")
            execute_process(
                    COMMAND "${VERILATOR_EXECUTABLE}" -V
                    OUTPUT_VARIABLE _verilator_version_output
                    ERROR_VARIABLE _verilator_version_error)
            set(_verilator_version_text "${_verilator_version_output}\n${_verilator_version_error}")
            string(REGEX MATCH "VERILATOR_ROOT[ \t]*=[ \t]*([^\r\n]+)"
                    _verilator_root_match "${_verilator_version_text}")
            set(VERILATOR_ROOT "${CMAKE_MATCH_1}")
            string(STRIP "${VERILATOR_ROOT}" VERILATOR_ROOT)
        endif ()

        if (NOT EXISTS "${VERILATOR_ROOT}/include/vltstd/vpi_user.h")
            message(FATAL_ERROR
                    "Could not find Verilator's standard VPI header under VERILATOR_ROOT='${VERILATOR_ROOT}'.")
        endif ()

        set(vpi_include_dir "${VERILATOR_ROOT}/include/vltstd" CACHE PATH
                "Path to the VPI include directory" FORCE)
        set(VERILATOR_ROOT "${VERILATOR_ROOT}" PARENT_SCOPE)
        message(STATUS "Verilator VPI header: ${vpi_include_dir}/vpi_user.h")
    else ()
        set(vpi_include_dir "${existing_vpi_include_dir}" CACHE PATH "Path to the VPI include directory")
        if (NOT vpi_include_dir)
            message(FATAL_ERROR
                    "VPI_INCLUDE_DIR environment variable must be set or provided manually.")
        endif ()
        set(existing_vpi_include_dir "${vpi_include_dir}")
        target_link_libraries(${target} PRIVATE vpi)

        if (NOT VIP_REGRESSION_CHILD)
            string(REGEX REPLACE "^vip_" "" project_suffix "${PROJECT_NAME}")
            set(build_dir "${PROJECT_SOURCE_DIR}/cmake-build-verilator")
            add_custom_target(verilator_${project_suffix}
                    COMMAND "${CMAKE_COMMAND}"
                            -S "${PROJECT_SOURCE_DIR}"
                            -B "${build_dir}"
                            -G "${CMAKE_GENERATOR}"
                            -DCMAKE_BUILD_TYPE:STRING=Release
                            -DCMAKE_C_COMPILER:FILEPATH=${CMAKE_C_COMPILER}
                            -DCMAKE_CXX_COMPILER:FILEPATH=${CMAKE_CXX_COMPILER}
                            -DVIP_PROFILE_OVERRIDE:STRING=${VIP_PROFILE}
                            -DVIP_VPI_FLAVOR:STRING=VERILATOR
                    COMMAND "${CMAKE_COMMAND}"
                            --build "${build_dir}"
                            --config Release
                            --target ${target}
                            --parallel
                    BYPRODUCTS "${build_dir}/${CMAKE_SHARED_LIBRARY_PREFIX}${target}${CMAKE_SHARED_LIBRARY_SUFFIX}"
                    USES_TERMINAL
                    VERBATIM)
        endif ()
    endif ()

    target_include_directories(${target} PRIVATE "${vpi_include_dir}")
    set(vpi_include_dir "${vpi_include_dir}" PARENT_SCOPE)
    set(VIP_EXISTING_VPI_INCLUDE_DIR "${existing_vpi_include_dir}" PARENT_SCOPE)
endfunction()

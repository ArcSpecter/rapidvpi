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

if (CMAKE_SCRIPT_MODE_FILE STREQUAL CMAKE_CURRENT_LIST_FILE)
    cmake_minimum_required(VERSION 3.20)
    find_package(Python3 3.8 REQUIRED COMPONENTS Interpreter)

    # Forward arguments after the script-mode command's '--' separator.
    set(args)
    set(forward OFF)
    math(EXPR last "${CMAKE_ARGC} - 1")
    foreach (index RANGE 1 ${last})
        if (forward)
            string(REPLACE ";" "\\;" arg "${CMAKE_ARGV${index}}")
            list(APPEND args "${arg}")
        elseif (CMAKE_ARGV${index} STREQUAL "--")
            set(forward ON)
        endif ()
    endforeach ()
    execute_process(
            COMMAND "${Python3_EXECUTABLE}"
                    "${CMAKE_CURRENT_LIST_DIR}/../regression/build_vip_regression.py" build ${args}
            COMMAND_ERROR_IS_FATAL ANY)
    return()
endif ()

include_guard(GLOBAL)

set(VIP_REGRESSION_CHILD OFF CACHE BOOL "Configure one VIP regression child")
mark_as_advanced(VIP_REGRESSION_CHILD)

function(vip_add_regression)
    cmake_parse_arguments(PARSE_ARGV 0 VIP "" "TARGET;PROFILE_HEADER"
            "FORWARD_CACHE;EXISTING_ARGS")

    if (VIP_REGRESSION_CHILD)
        # Use the actual library path for each generator configuration.
        set_target_properties(${VIP_TARGET} PROPERTIES
                LIBRARY_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_BINARY_DIR}"
                RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_BINARY_DIR}")
        file(GENERATE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/vip-regression-library-$<CONFIG>.txt"
                CONTENT "$<TARGET_FILE:${VIP_TARGET}>\n")
        return()
    endif ()

    # Keep project defaults out of the cache so edits take effect on reconfigure.
    if (DEFINED CACHE{REGRESSION_PROFILE_JOBS})
        set(REGRESSION_PROFILE_JOBS "$CACHE{REGRESSION_PROFILE_JOBS}")
    elseif (NOT DEFINED REGRESSION_PROFILE_JOBS)
        set(REGRESSION_PROFILE_JOBS 2)
    endif ()
    if (DEFINED CACHE{REGRESSION_COMPILE_JOBS})
        set(REGRESSION_COMPILE_JOBS "$CACHE{REGRESSION_COMPILE_JOBS}")
    elseif (NOT DEFINED REGRESSION_COMPILE_JOBS)
        set(REGRESSION_COMPILE_JOBS 4)
    endif ()
    set(REGRESSION_PROFILES ALL CACHE STRING "VIP regression profiles (ALL or a semicolon-separated list)")

    set(python_args)
    foreach (variable IN ITEMS Python3_EXECUTABLE Python3_ROOT_DIR)
        if (DEFINED ${variable})
            list(APPEND python_args "-D${variable}:PATH=${${variable}}")
        endif ()
    endforeach ()

    # Forward build inputs explicitly. Each child keeps its own discovery/build cache.
    set(cache_args)
    set(forward_cache
            CMAKE_MAKE_PROGRAM CMAKE_GENERATOR_INSTANCE
            CMAKE_TOOLCHAIN_FILE CMAKE_SYSROOT CMAKE_SYSROOT_COMPILE CMAKE_SYSROOT_LINK
            CMAKE_PREFIX_PATH CMAKE_MODULE_PATH CMAKE_FIND_ROOT_PATH
            CMAKE_PROJECT_TOP_LEVEL_INCLUDES
            CMAKE_FIND_ROOT_PATH_MODE_PROGRAM CMAKE_FIND_ROOT_PATH_MODE_LIBRARY
            CMAKE_FIND_ROOT_PATH_MODE_INCLUDE CMAKE_FIND_ROOT_PATH_MODE_PACKAGE
            CMAKE_PROGRAM_PATH CMAKE_LIBRARY_PATH CMAKE_INCLUDE_PATH
            CMAKE_INSTALL_PREFIX CMAKE_COMPILE_WARNING_AS_ERROR CMAKE_LINKER
            CMAKE_C_COMPILER CMAKE_CXX_COMPILER
            CMAKE_C_COMPILER_ARG1 CMAKE_CXX_COMPILER_ARG1
            CMAKE_C_COMPILER_TARGET CMAKE_CXX_COMPILER_TARGET
            CMAKE_C_COMPILER_EXTERNAL_TOOLCHAIN CMAKE_CXX_COMPILER_EXTERNAL_TOOLCHAIN
            CMAKE_C_COMPILER_LAUNCHER CMAKE_CXX_COMPILER_LAUNCHER
            CMAKE_C_FLAGS CMAKE_C_FLAGS_RELEASE CMAKE_CXX_FLAGS CMAKE_CXX_FLAGS_RELEASE
            CMAKE_EXE_LINKER_FLAGS CMAKE_EXE_LINKER_FLAGS_RELEASE
            CMAKE_SHARED_LINKER_FLAGS CMAKE_SHARED_LINKER_FLAGS_RELEASE
            ${VIP_FORWARD_CACHE})
    set(generator_args -G "${CMAKE_GENERATOR}")
    if (CMAKE_GENERATOR_PLATFORM)
        list(APPEND generator_args -A "${CMAKE_GENERATOR_PLATFORM}")
    endif ()
    if (CMAKE_GENERATOR_TOOLSET)
        string(REPLACE ";" "\\;" toolset "${CMAKE_GENERATOR_TOOLSET}")
        list(APPEND generator_args -T "${toolset}")
    endif ()
    foreach (variable IN LISTS forward_cache)
        if (DEFINED ${variable})
            get_property(type CACHE "${variable}" PROPERTY TYPE)
            if (NOT type OR type STREQUAL "UNINITIALIZED" OR type STREQUAL "INTERNAL")
                set(type STRING)
            endif ()
            string(REPLACE ";" "\\;" value "${${variable}}")
            list(APPEND cache_args "-D${variable}:${type}=${value}")
        else ()
            list(APPEND cache_args "-U${variable}")
        endif ()
    endforeach ()

    foreach (backend IN ITEMS questa verilator)
        if (backend STREQUAL "questa")
            set(flavor EXISTING)
            set(backend_args "${VIP_EXISTING_ARGS}")
        else ()
            set(flavor VERILATOR)
            set(backend_args "")
        endif ()
        add_custom_target(vip_${backend}_regression
                COMMAND "${CMAKE_COMMAND}" ${python_args} -P "${CMAKE_CURRENT_FUNCTION_LIST_FILE}" --
                        --cmake "${CMAKE_COMMAND}"
                        --source "${PROJECT_SOURCE_DIR}"
                        --root "${PROJECT_SOURCE_DIR}/cmake-build-${backend}-regression"
                        --target "${VIP_TARGET}"
                        --profile-header "${VIP_PROFILE_HEADER}"
                        --backend "${backend}"
                        --flavor "${flavor}"
                        "--profiles=${REGRESSION_PROFILES}"
                        "--build-jobs=${REGRESSION_PROFILE_JOBS}"
                        "--compile-jobs=${REGRESSION_COMPILE_JOBS}"
                        -- ${generator_args} ${cache_args} ${backend_args}
                COMMENT "Building ${backend} VIP regression libraries"
                USES_TERMINAL
                VERBATIM)
    endforeach ()
endfunction()

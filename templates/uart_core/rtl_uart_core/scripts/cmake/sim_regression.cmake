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

set(_rtl_regression_script "${CMAKE_CURRENT_LIST_DIR}/../sim/regression/run_regression.py")

# Explicit cache values win over project settings, including the limits that
# the controller forwards into a child's cache.
function(_rtl_regression_setting name fallback)
    get_property(has_cache_value CACHE "${name}" PROPERTY VALUE SET)
    if(has_cache_value)
        get_property(value CACHE "${name}" PROPERTY VALUE)
        set("${name}" "${value}" PARENT_SCOPE)
    elseif(NOT DEFINED "${name}")
        set("${name}" "${fallback}" PARENT_SCOPE)
    endif()
endfunction()

_rtl_regression_setting(REGRESSION_PROFILE_JOBS 2)
_rtl_regression_setting(REGRESSION_COMPILE_JOBS 4)
_rtl_regression_setting(REGRESSION_TIMEOUT_SEC 600)
_rtl_regression_setting(REGRESSION_PROFILES ALL)

# The normal target commands are passed as argv to the same controller's stage
# entry point only inside regression children.
if(RTL_REGRESSION_CHILD)
    get_property(_rtl_regression_profile CACHE RTL_PROFILE PROPERTY VALUE)
    if(NOT RTL_REGRESSION_CHILD MATCHES "^(questa|verilator)$"
       OR "${_rtl_regression_profile}" STREQUAL ""
       OR NOT RTL_REGRESSION_PYTHON OR NOT RTL_REGRESSION_VIP_LIBRARY)
        message(FATAL_ERROR "Incomplete regression child configuration")
    endif()
    set(RTL_PROFILE "${_rtl_regression_profile}")
    set(_rtl_regression_stage
        "${RTL_REGRESSION_PYTHON}" "${_rtl_regression_script}" stage
        --build-dir "${CMAKE_CURRENT_BINARY_DIR}"
    )
    set(RTL_REGRESSION_BUILD_COMMAND ${_rtl_regression_stage} --phase build --)
    set(RTL_REGRESSION_SIM_COMMAND
        ${_rtl_regression_stage} --phase sim --timeout "${REGRESSION_TIMEOUT_SEC}" --
    )
endif()

function(rtl_add_regression_targets)
    if(RTL_REGRESSION_CHILD)
        return()
    endif()

    foreach(setting IN ITEMS REGRESSION_PROFILE_JOBS REGRESSION_COMPILE_JOBS)
        if(NOT "${${setting}}" MATCHES "^[1-9][0-9]*$")
            message(FATAL_ERROR "${setting} must be a positive integer")
        endif()
    endforeach()
    if(NOT "${REGRESSION_TIMEOUT_SEC}" MATCHES "^([0-9]+([.][0-9]*)?|[.][0-9]+)$"
       OR NOT REGRESSION_TIMEOUT_SEC GREATER 0)
        message(FATAL_ERROR "REGRESSION_TIMEOUT_SEC must be a positive number")
    endif()

    set(profiles "${REGRESSION_PROFILES}")
    if(profiles STREQUAL "ALL")
        set(profiles "${RTL_PROFILES}")
    elseif("ALL" IN_LIST profiles)
        message(FATAL_ERROR "REGRESSION_PROFILES cannot combine ALL and explicit identifiers")
    endif()
    if(profiles STREQUAL "")
        message(FATAL_ERROR "REGRESSION_PROFILES must select at least one profile")
    endif()
    set(selected "")
    set(profile_args "")
    foreach(profile IN LISTS profiles)
        if(NOT "${profile}" IN_LIST RTL_PROFILES)
            message(FATAL_ERROR
                "Unknown regression profile '${profile}'. Available: ${RTL_PROFILES}")
        endif()
        if("${profile}" IN_LIST selected)
            message(FATAL_ERROR "Duplicate regression profile '${profile}'")
        endif()
        list(APPEND selected "${profile}")
        list(APPEND profile_args --profile "${profile}")
    endforeach()

    set(configure_args "--cmake-option=-G${CMAKE_GENERATOR}")
    if(CMAKE_GENERATOR_PLATFORM)
        list(APPEND configure_args "--cmake-option=-A${CMAKE_GENERATOR_PLATFORM}")
    endif()
    if(CMAKE_GENERATOR_TOOLSET)
        list(APPEND configure_args "--cmake-option=-T${CMAKE_GENERATOR_TOOLSET}")
    endif()
    foreach(setting IN ITEMS
        CMAKE_BUILD_TYPE CMAKE_CONFIGURATION_TYPES CMAKE_MAKE_PROGRAM
        CMAKE_GENERATOR_INSTANCE CMAKE_TOOLCHAIN_FILE CMAKE_SYSROOT
        CMAKE_C_COMPILER CMAKE_C_COMPILER_LAUNCHER
        CMAKE_CXX_COMPILER CMAKE_CXX_COMPILER_LAUNCHER
        CMAKE_PREFIX_PATH CMAKE_FIND_ROOT_PATH
    )
        if(DEFINED ${setting})
            string(REPLACE ";" "\\;" value "${${setting}}")
            list(APPEND configure_args "--cmake-option=-D${setting}=${value}")
        endif()
    endforeach()

    foreach(backend IN ITEMS questa verilator)
        if(TARGET sim_${backend}_run)
            add_custom_target(sim_${backend}_regression_run
                COMMAND python3 "${_rtl_regression_script}" run
                    --project "${PROJECT_NAME}"
                    --backend "${backend}"
                    --source "${CMAKE_CURRENT_SOURCE_DIR}"
                    --output "${CMAKE_CURRENT_BINARY_DIR}/${backend}/regression"
                    --manifest "${CMAKE_CURRENT_SOURCE_DIR}/../${VIP_DESIGN_NAME}/cmake-build-${backend}-regression/vip_regression_manifest.json"
                    --cmake "${CMAKE_COMMAND}" "--config=$<CONFIG>"
                    --profile-jobs "${REGRESSION_PROFILE_JOBS}"
                    --compile-jobs "${REGRESSION_COMPILE_JOBS}"
                    --timeout "${REGRESSION_TIMEOUT_SEC}"
                    ${profile_args} ${configure_args}
                COMMENT "Running ${backend} multi-profile regression"
                USES_TERMINAL
                VERBATIM
            )
        endif()
    endforeach()
endfunction()

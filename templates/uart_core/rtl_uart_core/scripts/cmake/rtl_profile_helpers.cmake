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

# Translate the selected simulation-top profile from the caller's manifest.
function(rtl_select_profile profile_name)
    if("${RTL_PROFILES}" STREQUAL "")
        message(FATAL_ERROR "RTL_PROFILES must list at least one DUT profile")
    endif()
    if(NOT "${profile_name}" IN_LIST RTL_PROFILES)
        string(REPLACE ";" ", " available_profiles "${RTL_PROFILES}")
        message(FATAL_ERROR "Unknown DUT profile '${profile_name}'. Available profiles: ${available_profiles}")
    endif()

    set(seen_profiles "")
    set(questa_options "")
    set(verilator_options "")
    foreach(profile IN LISTS RTL_PROFILES)
        if(NOT "${profile}" MATCHES "^[A-Za-z_][A-Za-z0-9_]*$")
            message(FATAL_ERROR "Invalid DUT profile identifier '${profile}' in RTL_PROFILES")
        endif()
        if("${profile}" IN_LIST seen_profiles)
            message(FATAL_ERROR "Duplicate DUT profile identifier '${profile}' in RTL_PROFILES")
        endif()
        list(APPEND seen_profiles "${profile}")

        set(profile_variable "RTL_PROFILE_${profile}")
        if(NOT DEFINED "${profile_variable}")
            message(FATAL_ERROR "Missing ${profile_variable} declaration for DUT profile '${profile}'")
        endif()

        set(seen_parameters "")
        # Values are scalar tokens accepted by both simulators. Strings and
        # compound expressions that require backend-specific quoting are unsupported.
        foreach(assignment IN LISTS ${profile_variable})
            if(NOT "${assignment}" MATCHES "^([A-Za-z_][A-Za-z0-9_$]*)=[^= \t\r\n;$]+$")
                message(FATAL_ERROR "Malformed parameter assignment '${assignment}' in ${profile_variable}. Expected NAME=VALUE with one scalar value token")
            endif()
            set(parameter "${CMAKE_MATCH_1}")
            if("${parameter}" IN_LIST seen_parameters)
                message(FATAL_ERROR "Duplicate parameter '${parameter}' in ${profile_variable}")
            endif()
            list(APPEND seen_parameters "${parameter}")

            if("${profile}" STREQUAL "${profile_name}")
                list(APPEND questa_options "-g/${RTL_TOP_MODULE}/${assignment}")
                list(APPEND verilator_options "-G${assignment}")
            endif()
        endforeach()
    endforeach()

    set(QUESTA_PROFILE_OPTIONS "${questa_options}" PARENT_SCOPE)
    set(VERILATOR_PROFILE_OPTIONS "${verilator_options}" PARENT_SCOPE)
endfunction()

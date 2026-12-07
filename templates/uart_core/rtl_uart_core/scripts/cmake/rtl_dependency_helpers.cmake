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

# Import already checked-out ext/<module_name>/scripts/cmake/rtl_sources.cmake
# manifests using the caller's Questa settings.
include_guard(GLOBAL)

function(rtl_import_module module_name)
  if("${module_name}" STREQUAL "")
    message(FATAL_ERROR "rtl_import_module called with an empty module name")
  endif()
  if("${module_name}" MATCHES "[/\\\\;]" OR "${module_name}" MATCHES "^[.][.]?$")
    message(FATAL_ERROR "Invalid RTL dependency name '${module_name}'. Expected a single directory name under EXT_DIR.")
  endif()

  if("${EXT_DIR}" STREQUAL "")
    message(FATAL_ERROR "EXT_DIR must be set before rtl_import_module(${module_name})")
  endif()
  get_filename_component(ext_root "${EXT_DIR}" ABSOLUTE)
  if(NOT IS_DIRECTORY "${ext_root}")
    message(FATAL_ERROR "EXT_DIR is not a directory: ${ext_root}")
  endif()

  get_property(imported_modules GLOBAL PROPERTY RTL_IMPORTED_MODULES)
  if("${module_name}" IN_LIST imported_modules)
    message(STATUS "RTL dependency already imported: ${module_name}")
    return()
  endif()

  set(dependency_dir "${ext_root}/${module_name}")
  if(NOT IS_DIRECTORY "${dependency_dir}")
    message(FATAL_ERROR "RTL dependency directory is missing or invalid: ${dependency_dir}")
  endif()

  set(manifest "${dependency_dir}/scripts/cmake/rtl_sources.cmake")
  if(NOT EXISTS "${manifest}" OR IS_DIRECTORY "${manifest}")
    message(FATAL_ERROR "Missing RTL source manifest for dependency '${module_name}': ${manifest}")
  endif()

  # The manifest shares variable names with the parent project.
  set(SRC_DIR "${dependency_dir}/src")
  set(RTL_SOURCES "")
  include("${manifest}")
  if("${RTL_SOURCES}" STREQUAL "")
    message(FATAL_ERROR "RTL source manifest for dependency '${module_name}' has no RTL_SOURCES entries: ${manifest}")
  endif()

  foreach(source IN LISTS RTL_SOURCES)
    if(NOT IS_ABSOLUTE "${source}" OR NOT EXISTS "${source}" OR IS_DIRECTORY "${source}")
      message(FATAL_ERROR "Invalid RTL source entry '${source}' in ${manifest}. Expected an existing absolute file path.")
    endif()
    file(RELATIVE_PATH relative_source "${SRC_DIR}" "${source}")
    if(IS_ABSOLUTE "${relative_source}" OR relative_source MATCHES "^[.][.](/|$)")
      message(FATAL_ERROR "Invalid RTL source entry '${source}' in ${manifest}. Expected a source under ${SRC_DIR}.")
    endif()

    list(APPEND QUESTA_INIT_COMMANDS
      COMMAND ${CMAKE_COMMAND} -E chdir "${QUESTA_SIM_DIR}"
      vlog ${VLOG_OPTIONS}
      -work "${WORK_LIB}"
      "${source}"
    )
  endforeach()

  message(STATUS "Importing RTL dependency: ${module_name}")
  set_property(GLOBAL APPEND PROPERTY RTL_IMPORTED_MODULES "${module_name}")
  set(QUESTA_INIT_COMMANDS "${QUESTA_INIT_COMMANDS}" PARENT_SCOPE)
endfunction()

function(rtl_import_modules)
  # A list with a single empty item looks the same as an empty list.
  if(ARGC EQUAL 1 AND "${ARGV}" STREQUAL "")
    message(FATAL_ERROR "rtl_import_modules called with an empty module name")
  endif()
  foreach(module_name IN LISTS ARGV)
    rtl_import_module("${module_name}")
  endforeach()
  if(DEFINED QUESTA_INIT_COMMANDS)
    set(QUESTA_INIT_COMMANDS "${QUESTA_INIT_COMMANDS}" PARENT_SCOPE)
  endif()
endfunction()

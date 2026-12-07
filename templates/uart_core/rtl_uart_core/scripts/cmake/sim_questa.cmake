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

# Set up the caller-scope settings used by the RTL dependency import helpers.
macro(rtl_questa_prepare)
    set(VLOG_OPTIONS
        -64
        -sv
    )
    set(VSIM_OPTIONS
        -64
        -t 1ps
        -onfinish stop
    )

    set(QUESTA_SIM_DIR "${CMAKE_CURRENT_BINARY_DIR}/questa")
    file(MAKE_DIRECTORY "${QUESTA_SIM_DIR}")
    if(RTL_REGRESSION_CHILD STREQUAL "questa")
        list(APPEND VLOG_OPTIONS -modelsimini "${QUESTA_SIM_DIR}/modelsim.ini")
    endif()
    set(WORK_LIB "work")
    set(WORK_LIB_DIR "${QUESTA_SIM_DIR}/${WORK_LIB}")
    if(NOT DEFINED QUESTA_INIT_COMMANDS)
        set(QUESTA_INIT_COMMANDS "")
    endif()
endmacro()

function(rtl_questa_add_targets)
    set(QUESTA_RUN_SCRIPT "${CMAKE_CURRENT_SOURCE_DIR}/scripts/sim/questa/questa_run.tcl")
    set(QUESTA_RUN_GUI_SCRIPT "${CMAKE_CURRENT_SOURCE_DIR}/scripts/sim/questa/questa_run_gui.tcl")
    set(VPI_MODULE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../${VIP_DESIGN_NAME}/cmake-build-release")
    set(VPI_MODULE_NAME "${VPI_MODULE_DIR}/lib${VIP_DESIGN_NAME}.so")
    set(vmap_commands COMMAND vmap "${WORK_LIB}" "${WORK_LIB_DIR}")
    if(RTL_REGRESSION_CHILD STREQUAL "questa")
        set(VPI_MODULE_NAME "${RTL_REGRESSION_VIP_LIBRARY}")
        set(QUESTA_RUN_SCRIPT "${CMAKE_CURRENT_SOURCE_DIR}/scripts/sim/regression/questa_run.tcl")
        set(models_ini "${QUESTA_SIM_DIR}/modelsim.ini")
        set(questa_env "${CMAKE_COMMAND}" -E env "MODELSIM=${models_ini}")
        set(vmap_commands
            COMMAND "${CMAKE_COMMAND}" -E chdir "${QUESTA_SIM_DIR}"
                "${CMAKE_COMMAND}" -E env --unset=MODELSIM vmap -c
            COMMAND "${CMAKE_COMMAND}" -E chdir "${QUESTA_SIM_DIR}"
                vmap -ini "${models_ini}" "${WORK_LIB}" "${WORK_LIB_DIR}"
        )
        set(compile_stage ${RTL_REGRESSION_BUILD_COMMAND})
        set(sim_stage ${RTL_REGRESSION_SIM_COMMAND})
        set(make_jobs -j1)
        set(batch_options -ini "${models_ini}" -l /dev/null -wlfdeleteonquit)
    endif()

    # Dependency commands from the caller precede local sources and the wrapper.
    foreach(source IN ITEMS ${RTL_SOURCES} "${SIM_WRAPPER_SOURCE}")
        list(APPEND QUESTA_INIT_COMMANDS
            COMMAND "${CMAKE_COMMAND}" -E chdir "${QUESTA_SIM_DIR}"
            vlog ${VLOG_OPTIONS}
            -work "${WORK_LIB}"
            "${source}"
        )
    endforeach()

    if(RTL_REGRESSION_CHILD STREQUAL "questa")
        # The generated compile recipe captures source order, dependency
        # membership and vlog options without hashing the RTL source contents.
        string(SHA256 init_fingerprint "${vmap_commands};${QUESTA_INIT_COMMANDS}")
        file(GENERATE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/CMakeFiles/rtl-questa-init.fingerprint"
            CONTENT "${init_fingerprint}\n")
    endif()

    add_custom_target(sim_questa_init
        # A normal build's regression children live below QUESTA_SIM_DIR.
        COMMAND "${CMAKE_COMMAND}" -E remove_directory "${WORK_LIB_DIR}"
        COMMAND "${CMAKE_COMMAND}" -E remove -f "${QUESTA_SIM_DIR}/${WORK_LIB}.mak"
            "${QUESTA_SIM_DIR}/.stamp" "${QUESTA_SIM_DIR}/modelsim.ini"
            "${QUESTA_SIM_DIR}/transcript" "${QUESTA_SIM_DIR}/vsim.wlf"
        COMMAND "${CMAKE_COMMAND}" -E make_directory "${QUESTA_SIM_DIR}"
        COMMAND "${CMAKE_COMMAND}" -E chdir "${QUESTA_SIM_DIR}" vlib "${WORK_LIB}"
        ${vmap_commands}
        ${QUESTA_INIT_COMMANDS}
        COMMAND ${questa_env} bash -c "cd -- \"$1\" && vmake \"$2\" > \"$2.mak\""
        _ "${QUESTA_SIM_DIR}" "${WORK_LIB}"
        COMMENT "Initial QuestaSim compilation and vmake makefile generation"
        VERBATIM
    )

    add_custom_target(sim_questa_compile
        COMMAND "${CMAKE_COMMAND}" -E remove -f "${QUESTA_SIM_DIR}/.stamp"
        COMMAND "${CMAKE_COMMAND}" -E echo "Rebuilding QuestaSim libraries via make ..."
        COMMAND ${compile_stage} ${questa_env} "${CMAKE_COMMAND}" -E chdir "${QUESTA_SIM_DIR}"
            make ${make_jobs} -f "${WORK_LIB}.mak"
        COMMAND "${CMAKE_COMMAND}" -E echo "QuestaSim make finished"
        COMMAND "${CMAKE_COMMAND}" -E touch "${QUESTA_SIM_DIR}/.stamp"
        COMMENT "Compiling all units into libraries (incremental via vmake)"
        VERBATIM
    )

    add_custom_target(sim_questa_run
        COMMAND ${sim_stage} env LD_PRELOAD=/usr/lib64/libstdc++.so.6
        vsim -c
        ${VSIM_OPTIONS}
        ${batch_options}
        ${QUESTA_PROFILE_OPTIONS}
        "${RTL_TOP_MODULE}"
        -pli "${VPI_MODULE_NAME}"
        -do "${QUESTA_RUN_SCRIPT}"
        WORKING_DIRECTORY "${QUESTA_SIM_DIR}"
        DEPENDS sim_questa_compile
        COMMENT "Running QuestaSim simulation with modern libstdc++ (batch mode)"
        VERBATIM
    )

    add_custom_target(sim_questa_run_gui
        COMMAND env LD_PRELOAD=/usr/lib64/libstdc++.so.6
        vsim -gui
        ${VSIM_OPTIONS}
        ${QUESTA_PROFILE_OPTIONS}
        "${RTL_TOP_MODULE}"
        -pli "${VPI_MODULE_NAME}"
        -do "${QUESTA_RUN_GUI_SCRIPT}"
        WORKING_DIRECTORY "${QUESTA_SIM_DIR}"
        DEPENDS sim_questa_compile
        COMMENT "Running QuestaSim simulation with modern libstdc++ (GUI mode)"
        VERBATIM
    )
endfunction()

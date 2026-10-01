##########################################################################################
# FUNCTIONAL TIMING CONSTRAINTS — CORTEX-M0 CMSDK SYSTEM
#
# PURPOSE
# -------
# This file defines the functional timing environment used by Design Compiler
# and later exported to ICC2 through the generated SDC.
#
# The constraints are adapted from the Arm CMSDK example timing budgets and
# adjusted for the SAED05 implementation flow used in this course.
#
# IMPORTANT:
#
#   - No TSMC technology data is used here.
#   - Timing budgets are expressed as fractions of the main clock period.
#   - Optional ports are constrained only if they exist in the elaborated
#     design.
#
# The main timing target is defined by CLOCK_PERIOD_NS in project_config.tcl.
#
# STUDENTS:
#
# Keep this file unchanged for the baseline implementation.
#
# If the project asks you to explore a different operating frequency, change
# CLOCK_PERIOD_NS in project_config.tcl rather than manually rewriting the
# individual timing budgets below.
##########################################################################################


##########################################################################################
# CLOCK-CYCLE FRACTIONS
#
# Many interface timing budgets are expressed as fractions of the main system
# clock period.
#
# For example, if:
#
#       CLOCK_PERIOD_NS = 20 ns
#
# then:
#
#       cycle50 = 10 ns
#       cycle60 = 12 ns
#       cycle80 = 16 ns
#
# Expressing timing constraints this way allows the full timing environment to
# scale automatically when CLOCK_PERIOD_NS is changed.
#
# >>> STUDENTS: DO NOT MODIFY THESE EXPRESSIONS <<<
##########################################################################################

set cycle90 [expr 0.90 * $CLOCK_PERIOD_NS]
set cycle80 [expr 0.80 * $CLOCK_PERIOD_NS]
set cycle70 [expr 0.70 * $CLOCK_PERIOD_NS]
set cycle60 [expr 0.60 * $CLOCK_PERIOD_NS]
set cycle50 [expr 0.50 * $CLOCK_PERIOD_NS]
set cycle40 [expr 0.40 * $CLOCK_PERIOD_NS]
set cycle30 [expr 0.30 * $CLOCK_PERIOD_NS]
set cycle20 [expr 0.20 * $CLOCK_PERIOD_NS]
set cycle10 [expr 0.10 * $CLOCK_PERIOD_NS]


##########################################################################################
# HELPER PROCEDURES
#
# The CMSDK configuration may contain optional interfaces depending on the
# selected system features.
#
# These helper procedures apply a constraint only when the corresponding port
# actually exists.
#
# This prevents the SDC from failing when an optional signal is absent.
#
# port_collection
#   Returns the collection of ports matching a name or wildcard pattern.
#
# set_in_delay_if_exists
#   Applies both maximum and minimum input delay constraints when the port
#   exists.
#
# set_out_delay_if_exists
#   Applies both maximum and minimum output delay constraints when the port
#   exists.
#
# set_case_if_exists
#   Applies a static logic value to a port when it exists.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

proc port_collection {pattern} {
    return [get_ports -quiet $pattern]
}

proc set_in_delay_if_exists {clk max_delay pattern} {
    set p [port_collection $pattern]
    if {[sizeof_collection $p] > 0} {
        set_input_delay  -clock $clk -max $max_delay $p
        set_input_delay  -clock $clk -min 0.0        $p
    }
}

proc set_out_delay_if_exists {clk max_delay pattern} {
    set p [port_collection $pattern]
    if {[sizeof_collection $p] > 0} {
        set_output_delay -clock $clk -max $max_delay $p
        set_output_delay -clock $clk -min 0.0        $p
    }
}

proc set_case_if_exists {value pattern} {
    set p [port_collection $pattern]
    if {[sizeof_collection $p] > 0} {
        set_case_analysis $value $p
    }
}


##########################################################################################
# CLOCKS
#
# The CMSDK system contains several clock domains.
#
# Main system-related clocks:
#
#   FCLK
#       Processor free-running clock.
#
#   HCLK
#       AHB/system clock.
#
#   SCLK
#       System-related clock.
#
#   PCLKG
#       Gated peripheral clock.
#
#   PCLK
#       Peripheral clock.
#
# The main clocks use CLOCK_PERIOD_NS.
#
# Each real clock receives:
#
#   - A period
#   - A 50% duty-cycle waveform
#   - Setup clock uncertainty
#   - Hold clock uncertainty
#
# A clock is created only when the corresponding top-level port exists.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

foreach clk {FCLK HCLK SCLK PCLKG PCLK} {
    set p [get_ports -quiet $clk]
    if {[sizeof_collection $p] > 0} {
        create_clock -name $clk -period $CLOCK_PERIOD_NS -waveform [list 0 [expr $CLOCK_PERIOD_NS/2.0]] $p
        set_clock_uncertainty -setup $CLOCK_UNCERTAINTY_NS [get_clocks $clk]
        set_clock_uncertainty -hold  $CLOCK_UNCERTAINTY_NS [get_clocks $clk]
    }
}


##########################################################################################
# VIRTUAL SYSTEM CLOCK
#
# VCLK is a VIRTUAL CLOCK.
#
# A virtual clock is not attached to a physical design port. Instead, it
# provides a timing reference for external interfaces.
#
# VCLK is used throughout this file to constrain signals whose timing is
# referenced to the external system environment rather than directly to one
# particular physical clock port.
#
# It uses the same period as the main system clock.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

create_clock -name VCLK -period $CLOCK_PERIOD_NS -waveform [list 0 [expr $CLOCK_PERIOD_NS/2.0]]
set_clock_uncertainty -setup $CLOCK_UNCERTAINTY_NS [get_clocks VCLK]
set_clock_uncertainty -hold  $CLOCK_UNCERTAINTY_NS [get_clocks VCLK]


##########################################################################################
# DEBUG CLOCKS
#
# These clocks are created only when INCLUDE_DEBUG is enabled.
#
# DCLK
#   Debug-related system clock using the main system clock period.
#
# SWCLKTCK
#   Serial Wire Debug / JTAG clock using SWCLOCK_PERIOD_NS.
#
# SVCLK
#   Virtual debug clock used as an external timing reference for debug I/O.
#
# The SWD/JTAG clock domain is asynchronous relative to the main system clock
# domain.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

if {$INCLUDE_DEBUG} {
    set p [get_ports -quiet DCLK]
    if {[sizeof_collection $p] > 0} {
        create_clock -name DCLK -period $CLOCK_PERIOD_NS -waveform [list 0 [expr $CLOCK_PERIOD_NS/2.0]] $p
        set_clock_uncertainty -setup $CLOCK_UNCERTAINTY_NS [get_clocks DCLK]
        set_clock_uncertainty -hold  $CLOCK_UNCERTAINTY_NS [get_clocks DCLK]
    }

    set p [get_ports -quiet SWCLKTCK]
    if {[sizeof_collection $p] > 0} {
        create_clock -name SWCLKTCK -period $SWCLOCK_PERIOD_NS -waveform [list 0 [expr $SWCLOCK_PERIOD_NS/2.0]] $p
        set_clock_uncertainty -setup $CLOCK_UNCERTAINTY_NS [get_clocks SWCLKTCK]
        set_clock_uncertainty -hold  $CLOCK_UNCERTAINTY_NS [get_clocks SWCLKTCK]
    }

    create_clock -name SVCLK -period $SWCLOCK_PERIOD_NS -waveform [list 0 [expr $SWCLOCK_PERIOD_NS/2.0]]
    set_clock_uncertainty -setup $CLOCK_UNCERTAINTY_NS [get_clocks SVCLK]
    set_clock_uncertainty -hold  $CLOCK_UNCERTAINTY_NS [get_clocks SVCLK]

    # -------------------------------------------------------------------------
    # SYSTEM / DEBUG CLOCK-DOMAIN RELATIONSHIP
    #
    # The system and debug clocks are treated as asynchronous clock groups.
    #
    # -asynchronous
    #   Indicates that the two groups do not have a fixed phase relationship.
    #
    # -allow_paths
    #   Allows paths crossing between the groups to remain visible so explicit
    #   maximum-delay constraints can be applied below.
    #
    # The explicit set_max_delay constraints provide a bounded timing
    # requirement for paths crossing between the system and debug domains.
    #
    # >>> STUDENTS: DO NOT MODIFY <<<
    # -------------------------------------------------------------------------

    set sys_clks [get_clocks -quiet {HCLK SCLK FCLK DCLK VCLK PCLK PCLKG}]
    set dbg_clks [get_clocks -quiet {SWCLKTCK SVCLK}]
    if {([sizeof_collection $sys_clks] > 0) && ([sizeof_collection $dbg_clks] > 0)} {
        set_clock_groups -asynchronous -allow_paths -name debug_async -group $sys_clks -group $dbg_clks
        set_max_delay $CLOCK_PERIOD_NS -from $sys_clks -to $dbg_clks
        set_max_delay $CLOCK_PERIOD_NS -from $dbg_clks -to $sys_clks
    }
}


##########################################################################################
# FUNCTIONAL MODE
#
# The implementation is constrained for normal FUNCTIONAL operation.
#
# DFTSE
#   Design-for-test scan-enable control.
#
# RSTBYPASS
#   Reset-bypass control.
#
# Both are forced to logic 0 when present so that synthesis and timing
# analysis optimize the functional configuration rather than test or bypass
# behavior.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

# Disable DFT/reset-bypass behavior for the functional implementation used by the course.

set_case_if_exists 0 {DFTSE}
set_case_if_exists 0 {RSTBYPASS}


##########################################################################################
# RESET INPUTS
#
# Reset signals originate outside the synthesized block and therefore require
# input-delay constraints.
#
# The maximum delay is set to 60% of the corresponding clock period.
#
# PORESETn
#   Power-on reset.
#
# HRESETn
#   AHB/system reset.
#
# PRESETn
#   Peripheral reset.
#
# DBGRESETn
#   Debug-system reset.
#
# nTRST
#   JTAG debug reset.
#
# PORESETn uses the debug virtual clock when debug support is included.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

if {$INCLUDE_DEBUG} {
    set_in_delay_if_exists SVCLK $cycle60 {PORESETn}
} else {
    set_in_delay_if_exists VCLK  $cycle60 {PORESETn}
}

set_in_delay_if_exists VCLK  $cycle60 {HRESETn}
set_in_delay_if_exists VCLK  $cycle60 {PRESETn}
set_in_delay_if_exists VCLK  $cycle60 {DBGRESETn}
set_in_delay_if_exists SVCLK $cycle60 {nTRST}


##########################################################################################
# AHB-LITE EXTERNAL MEMORY INTERFACE
#
# The design exposes an AHB-Lite-style interface for external memory
# transactions.
#
# OUTPUT SIGNALS
# --------------
#
# HADDR
#   Address.
#
# HTRANS
#   Transfer type.
#
# HSIZE
#   Transfer size.
#
# HWRITE
#   Read/write direction.
#
# HWDATA
#   Write data.
#
# HREADY
#   Ready/transfer-completion indication.
#
# The address/control/write-data outputs are given a 50%-cycle budget.
# HREADY is given a tighter 30%-cycle output budget.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

foreach p {{HADDR[*]} {HTRANS[*]} {HSIZE[*]} {HWRITE}} {
    set_out_delay_if_exists VCLK $cycle50 $p
}

set_out_delay_if_exists VCLK $cycle50 {HWDATA[*]}
set_out_delay_if_exists VCLK $cycle30 {HREADY}


# -----------------------------------------------------------------------------
# EXTERNAL FLASH AND BOOT MEMORY INTERFACES
#
# Two possible external-memory interfaces are constrained using the same
# timing budget:
#
#       flash_*
#       boot_*
#
# hsel
#   Memory-select output.
#
# hreadyout
#   Ready response returned by the external memory.
#
# hrdata
#   Read data returned by the external memory.
#
# hresp
#   AHB response.
#
# An additional explicit maximum-delay constraint is applied from each
# *_hreadyout input to HREADY.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

foreach prefix {flash boot} {
    set_out_delay_if_exists VCLK $cycle50 ${prefix}_hsel
    set_in_delay_if_exists  VCLK $cycle40 ${prefix}_hreadyout
    set_in_delay_if_exists  VCLK $cycle60 ${prefix}_hrdata[*]
    set_in_delay_if_exists  VCLK $cycle60 ${prefix}_hresp

    set src [get_ports -quiet ${prefix}_hreadyout]
    set dst [get_ports -quiet HREADY]

    if {([sizeof_collection $src] > 0) && ([sizeof_collection $dst] > 0)} {
        set_max_delay [expr $cycle80 + $CLOCK_UNCERTAINTY_NS + 2.0] -from $src -to $dst
    }
}


##########################################################################################
# DEBUG INTERFACE
#
# These timing constraints are applied only when INCLUDE_DEBUG is enabled.
#
# Signals associated with SWD/JTAG communication use SVCLK as their external
# timing reference.
#
# CDBGPWRUPACK is referenced instead to VCLK because it interacts with the
# system-side debug power-management logic.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

if {$INCLUDE_DEBUG} {
    set_in_delay_if_exists  SVCLK $cycle60 {SWDITMS}
    set_in_delay_if_exists  SVCLK $cycle60 {TDI}
    set_out_delay_if_exists SVCLK $cycle60 {SWDO}
    set_out_delay_if_exists SVCLK $cycle60 {SWDOEN}
    set_out_delay_if_exists SVCLK $cycle60 {nTDOEN}
    set_out_delay_if_exists SVCLK $cycle60 {TDO}
    set_out_delay_if_exists SVCLK $cycle60 {CDBGPWRUPREQ}
    set_in_delay_if_exists  VCLK  $cycle30 {CDBGPWRUPACK}
}


##########################################################################################
# SYSTEM / PERIPHERAL I/O
#
# This section constrains the external peripheral interfaces of the CMSDK
# system.
#
# All timing is referenced to the virtual system clock VCLK.
#
# Interfaces include:
#
#   - Peripheral clock enable
#   - System-status signals
#   - UART interfaces
#   - Timer external inputs
#   - GPIO ports
#
# The exact ports present depend on the RTL configuration. The helper
# procedures safely ignore any ports that are absent.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################


# -----------------------------------------------------------------------------
# Peripheral clock control / system status
# -----------------------------------------------------------------------------

set_in_delay_if_exists  VCLK $cycle50 {PCLKEN}
set_out_delay_if_exists VCLK $cycle40 {APBACTIVE}

foreach p {SLEEPING SLEEPDEEP SYSRESETREQ WDOGRESETREQ LOCKUP LOCKUPRESET PMUENABLE} {
    set_out_delay_if_exists VCLK $cycle50 $p
}


# -----------------------------------------------------------------------------
# UART and timer inputs
# -----------------------------------------------------------------------------

foreach p {uart0_rxd uart1_rxd uart2_rxd timer0_extin timer1_extin} {
    set_in_delay_if_exists VCLK $cycle60 $p
}


# -----------------------------------------------------------------------------
# UART outputs
# -----------------------------------------------------------------------------

foreach p {uart0_txd uart0_txen uart1_txd uart1_txen uart2_txd uart2_txen} {
    set_out_delay_if_exists VCLK $cycle60 $p
}


# -----------------------------------------------------------------------------
# GPIO PORT 0
#
# p0_in
#   Input values from external pins.
#
# p0_out
#   Output values driven toward external pins.
#
# p0_outen
#   Output-enable controls.
#
# p0_altfunc
#   Alternate-function selection signals.
# -----------------------------------------------------------------------------

set_in_delay_if_exists  VCLK $cycle60 {p0_in[*]}
set_out_delay_if_exists VCLK $cycle60 {p0_out[*]}
set_out_delay_if_exists VCLK $cycle60 {p0_outen[*]}
set_out_delay_if_exists VCLK $cycle60 {p0_altfunc[*]}


# -----------------------------------------------------------------------------
# GPIO PORT 1
# -----------------------------------------------------------------------------

set_in_delay_if_exists  VCLK $cycle60 {p1_in[*]}
set_out_delay_if_exists VCLK $cycle60 {p1_out[*]}
set_out_delay_if_exists VCLK $cycle60 {p1_outen[*]}
set_out_delay_if_exists VCLK $cycle60 {p1_altfunc[*]}


##########################################################################################
# POWER-MANAGEMENT INTERFACE — CORTEX-M0
#
# These signals control or report low-power behavior of the Cortex-M0 system.
#
# GATEHCLK
#   Clock-gating-related output.
#
# WAKEUP
#   Wake-up indication.
#
# WICENREQ / WICENACK
#   Wake-up Interrupt Controller enable handshake.
#
# SLEEPHOLDREQn / SLEEPHOLDACKn
#   Sleep-hold handshake.
#
# These interface signals receive a 60%-cycle timing budget.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set_out_delay_if_exists VCLK $cycle60 {GATEHCLK}
set_out_delay_if_exists VCLK $cycle60 {WAKEUP}
set_in_delay_if_exists  VCLK $cycle60 {WICENREQ}
set_out_delay_if_exists VCLK $cycle60 {WICENACK}
set_in_delay_if_exists  VCLK $cycle60 {SLEEPHOLDREQn}
set_out_delay_if_exists VCLK $cycle60 {SLEEPHOLDACKn}


##########################################################################################
# STATIC CORTEX-M0 INTEGRATION SIGNALS
#
# Some Cortex-M0 integration inputs represent configuration information that
# does not change every clock cycle during normal operation.
#
# In this dual-core design, the relevant signals are examined independently
# for both processor instances:
#
#   u_cortex_m0_0
#   u_cortex_m0_1
#
# The constrained signal groups are:
#
#   STCALIB
#       SysTick calibration information.
#
#   ECOREVNUM
#       Engineering/core revision information.
#
# These signals are given a two-cycle setup requirement:
#
#       setup multicycle = 2
#       hold multicycle  = 1
#
# This tells the timing analyzer that these paths do not need to satisfy the
# normal single-cycle setup requirement.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

foreach core_inst {
    u_cmsdk_mcu_system/u_dual_cortex_m0/u_cortex_m0_0
    u_cmsdk_mcu_system/u_dual_cortex_m0/u_cortex_m0_1
} {
    foreach pin_name {STCALIB ECOREVNUM} {

        set p [get_pins -quiet "${core_inst}/${pin_name}*"]

        if {[sizeof_collection $p] > 0} {

            puts "INFO: Applying multicycle constraint to [sizeof_collection $p] pins matching ${core_inst}/${pin_name}*"

            set_multicycle_path 2 -setup -from $p -end
            set_multicycle_path 1 -hold  -from $p -end
        }
    }
}


##########################################################################################
# SIMPLE BLOCK-LEVEL ELECTRICAL ASSUMPTIONS
#
# Timing analysis also needs simple electrical assumptions about signals at
# the boundary of the synthesized block.
#
# INPUT TRANSITION
# ----------------
#
# Real external inputs do not transition instantaneously.
#
# INPUT_TRANSITION_NS provides a simple assumed transition time for all normal
# input signals.
#
# Actual clock ports are removed from this generic collection because their
# behavior is modeled separately by the clock definitions above.
#
#
# OUTPUT LOAD
# -----------
#
# OUTPUT_LOAD_PF represents the capacitive load driven by each top-level
# output.
#
# These are intentionally simple block-level assumptions for the educational
# implementation flow.
#
# Their values are defined in project_config.tcl.
#
# >>> STUDENTS: DO NOT MODIFY THESE COMMANDS <<<
##########################################################################################

# Exclude actual clock ports from the generic transition constraint.

set clk_ports [get_ports -quiet {FCLK HCLK SCLK PCLKG PCLK DCLK SWCLKTCK}]

set data_inputs [remove_from_collection [all_inputs] $clk_ports]

set_input_transition $INPUT_TRANSITION_NS $data_inputs

set_load $OUTPUT_LOAD_PF [all_outputs]


##########################################################################################
# END OF FUNCTIONAL TIMING CONSTRAINTS
##########################################################################################

# --------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2026 DESY
# SPDX-License-Identifier: CERN-OHL-W-2.0
# --------------------------------------------------------------------------- #
# --------------------------------------------------------------------------- #
# @brief: module.tcl Example
# --------------------------------------------------------------------------- #

setName         "module"
setInfo VENDOR  "DESY"
setConfig       CFG_RESET_TYPE "ASYNC"

proc doOnInit {} {
  addConfigAsHdl

  addSource [dict create File ../hdl/*.vhd Type "vhdl" Library ""]

  # # Create configuration dictionary for Timing Module
  # set module_timing_config \
  #   [dict create \
  #       CFG_ID          [expr {0x55500066}] \
  #       CFG_OUT_TRG_CNT 3 \
  #   ]

  # # Add 'timing' module with 'addModule' command to the module_b:: namespace
  # addModule [dict create InstanceName ins_timing File "$::fwk::LibPath/timing/tcl/module.tcl" Config "$module_timing_config"]

  # # Construct the address space of module (attach Timing module to it as well)
  # addAddressSpace [dict create Type rdl     Id module     File ../rdl/module_address_space.rdl]
  # addAddressSpace [dict create Type module  Id ins_timing   Parent module_b]

}

# runs on project creation
proc doOnCreate {} {
}
# runs after project creation
proc doPostCreate {} {
}
# runs before building project
proc doOnBuild {} {
}
# runs after building project
proc doPostBuild {} {
}
# runs on project simulation
proc doOnSim {} {
}
# runs after simulation ends
proc doPostSim {} {
}
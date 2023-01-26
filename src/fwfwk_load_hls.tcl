## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2019-2023 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2023-1-26
# @author Seyed Nima Omidsajedi  <nima.sajedi@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# Part of DESY FPGA Firmware Framework (fwk)
# Supplementary Tcl script for laoding Vitis HLS tool in the firmware framework.
# --------------------------------------------------------------------------- #
#!/usr/bin/env tclsh

set cfgFile [file join $::env(PWD) cfg/$::env(cfg).cfg]
source ./fwk/src/main.tcl

switch $env(hls_target) {
  "vitis_hls"   {
    ::fwfwk::main -c ${cfgFile} -t vitis_hls --colorterm $::env(COLORTERM)
    ::fwfwk::run init create
  }
  "vitis_hls_csim" {
    ::fwfwk::main -c ${cfgFile} -t vitis_hls --colorterm $::env(COLORTERM)  --hls_headers $::env(XILINX_HLS)
    ::fwfwk::run init csimulate
  }
  "vitis_hls_synth" {
    ::fwfwk::main -c ${cfgFile} -t vitis_hls --colorterm $::env(COLORTERM)  --hls_headers $::env(XILINX_HLS)
    ::fwfwk::run clean init synthesis
  }
  "vitis_hls_gui" {
    ::fwfwk::main -c ${cfgFile} -t vitis_hls --colorterm $::env(COLORTERM)  --hls_headers $::env(XILINX_HLS)
    ::fwfwk::run gui
  }
  default  {
    puts "Unrecognized command"
    return -1
  }
}

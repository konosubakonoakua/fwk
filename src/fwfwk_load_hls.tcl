## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2019-2021 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2019-12-22
# @author Lukasz Butkowski  <lukasz.butkowski@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# Part of DESY FPGA Firmware Framework (fwk)
# Main Tcl script for the firmware framework. Starting point.
# --------------------------------------------------------------------------- #
#!/usr/bin/env tclsh

set cfgFile [file join $::env(PWD) cfg/$::env(cfg).cfg]
source ./fwk/src/main.tcl
::fwfwk::main -c ${cfgFile} -t vitis_hls --colorterm $::env(COLORTERM)
::fwfwk::run init create

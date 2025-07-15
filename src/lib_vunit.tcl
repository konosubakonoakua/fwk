## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2021-2025 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2021-03-17
# @author Lukasz Butkowski  <lukasz.butkowski@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# Part of DESY FPGA Firmware Framework (fwk)
# Wrapper for OSVVM library
# --------------------------------------------------------------------------- #
setName "vunit"

# {osvvm Common CoSim DpRam Ethernet UART Axi4 Axi4Lite Axi4Stream SPI Wishbone}
# setConfig LIBS {osvvm Common CoSim DpRam Ethernet UART Axi4 Axi4Lite Axi4Stream SPI Wishbone}

proc doOnInit {} {
  # variable IncludeModule

  addSource [dict create File [file join ${::fwk::VunitPath} vhdl *.vhd]  Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl osvvm *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl array src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl check src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl com src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl core src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl data_types src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl dictionary src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl logging src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl path src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl random src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl run src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl string_ops src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]
  addSource [dict create File [file join ${::fwk::VunitPath} vhdl verification_components src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "vunit_lib"]

}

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
setName "osvvm"

# {osvvm Common CoSim DpRam Ethernet UART Axi4 Axi4Lite Axi4Stream SPI Wishbone}
setConfig LIBS {osvvm Common CoSim DpRam Ethernet UART Axi4 Axi4Lite Axi4Stream SPI Wishbone}

proc doOnInit {} {
  # variable IncludeModule
  variable VerString

  # ::fwk::getVersion [namespace current]
  # ::fwk::printInfo $VerString
  set IncludeModule [getConfig LIBS]

  if {[lsearch $IncludeModule "osvvm"] >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} osvvm *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm"]
  }
  if {[lsearch $IncludeModule "Common"] >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} Common src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_common"]
  }
  if {[lsearch -exact $IncludeModule "CoSim"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} CoSim src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_cosim"]
  }
  if {[lsearch -exact $IncludeModule "Ethernet"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} Ethernet src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_ethernet"]
  }
  if {[lsearch $IncludeModule "DpRam"] >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} DpRam src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_dpram"]
  }
  if {[lsearch $IncludeModule "UART"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} UART src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_uart"]
  }
  if {[lsearch $IncludeModule "Axi4*"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} AXI4 common src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_axi4"]
  }
  if {[lsearch -exact $IncludeModule "Axi4"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} AXI4 Axi4 src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_axi4"]
  }
  if {[lsearch -exact $IncludeModule "Axi4Lite"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} AXI4 Axi4Lite src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_axi4"]
  }
  if {[lsearch -exact $IncludeModule "Axi4Stream"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} AXI4 Axi4Stream src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_axi4"]
  }
  if {[lsearch -exact $IncludeModule "Wishbone"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} Wishbone src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_wishbone"]
  }
  if {[lsearch -exact $IncludeModule "SPI"]  >= 0}   {
    addSource [dict create File [file join ${::fwk::OsvvmPath} SPI_GuyEschemann src *.vhd] Type "VHDL 2008" UsedIn "simulation" Library "osvvm_spi"]
  }

}

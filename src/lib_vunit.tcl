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

  proc add_vhdl_files {path pattern type} {
    set vunitFiles [glob -types f [file join ${path} *.vhd]]
    foreach vfile $vunitFiles {
      if {[regexp $pattern $vfile]} { continue }
      addSource [dict create File $vfile Type $type UsedIn "simulation vunit" Library "vunit_lib"]
    }
  }

  set vunit_paths {}
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl array src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl check src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl com src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl core src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl data_types src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl data_types src api ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl dictionary src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl logging src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl path src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl random src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl run src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl string_ops src ]
  lappend vunit_paths [file join ${::fwk::VunitPath} vhdl verification_components src ]

  set osvvm_path  [file join ${::fwk::VunitPath} vhdl osvvm]
  set osvvm_files {}

  lappend osvvm_files [file join ${osvvm_path} OsvvmGlobalPkg.vhd]
  lappend osvvm_files [file join ${osvvm_path} NamePkg.vhd]
  lappend osvvm_files [file join ${osvvm_path} TranscriptPkg.vhd]
  lappend osvvm_files [file join ${osvvm_path} TextUtilPkg.vhd]
  lappend osvvm_files [file join ${osvvm_path} AlertLogPkg.vhd]
  lappend osvvm_files [file join ${osvvm_path} RandomBasePkg.vhd]
  lappend osvvm_files [file join ${osvvm_path} SortListPkg_int.vhd]
  lappend osvvm_files [file join ${osvvm_path} RandomPkg.vhd]

  # files filter to adapt to proper top language  and standard
  if { $::fwk::TopLanguage == "vhdl"} { # 93 standard
    # file with -93.vhdl 2002m.vhd and 2008m.vhd
    # not 2002p 2002 2008p 2019p
    set excludePattern "(2002p|2002|2008p|2008|2019|2019p).vhd"
    foreach path $vunit_paths {
      add_vhdl_files ${path} ${excludePattern} "VHDL"
    }
  } elseif {$::fwk::TopLanguage == "vhdl2008" } {
    # file with 2008.vhdl 2008m.vhd and 2008p.vhd
    # not 93 2002m 2002 2019p
    set excludePattern "(93|2002|2002m|2019|2019p).vhd"
    foreach path $vunit_paths {
      add_vhdl_files ${path} ${excludePattern} "VHDL 2008"
    }
  } elseif {$::fwk::TopLanguage == "vhdl2019" } {
    # file with 2019.vhd 2019p.vhd
    # not 93 2002m 2002 2008m 2008
    set excludePattern "(93|2002|2002m|2008m|2008).vhd"
    foreach path $vunit_paths {
      add_vhdl_files ${path} ${excludePattern} "VHDL 2019"
    }
  }

  foreach osvvm_file $osvvm_files {
      addSource [dict create File $osvvm_file Type $::fwk::TopLanguage UsedIn "simulation vunit" Library "osvvm"]
    }

}

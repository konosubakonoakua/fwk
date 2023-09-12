## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2021 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2021-03-17
# @author Lukasz Butkowski  <lukasz.butkowski@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# Part of DESY FPGA Firmware Framework (fwk)
# Contains procedures for rust_hdl tool
# --------------------------------------------------------------------------- #


# do not execute tool dependent stages (setPrjProperties setProperties)
variable SetPrjProperties 0

array set SourcesArray {}
variable SourcesArray
variable LibList {}

# ==============================================================================
proc cleanProject {PrjBuildName} {
  if { [file exists ${::fwfwk::ProjectPath}/teros_proj.yml] } {
    file delete -force ${::fwfwk::ProjectPath}/teros_proj.yml
  }
}

# ==============================================================================
proc createProject {PrjBuildName} {

  # set to include all OSVVM libs
  if {[info exists ::fwfwk::OsvvmPath] } {
    set ::fwfwk::lib::osvvm::IncludeModule {osvvm Common DpRam UART Axi4 Axi4Lite Axi4Stream}
  }

}


# ==============================================================================
proc saveProject {} {
  variable SourcesArray
  set terosYmlFile [open ${::fwfwk::ProjectPath}/teros_proj.yml w]

  puts $terosYmlFile "toplevel: \"dummyTopModule\""  
  puts $terosYmlFile "name: dummyProjName"
  puts $terosYmlFile "files:"

  foreach { lib sourcess } [ array get SourcesArray ] {

    foreach src $sourcess {
      puts $terosYmlFile "  - name: \"$src\""
      puts $terosYmlFile "    file_type: \"vhdlSource-2008\""
      puts $terosYmlFile "    is_include_file: false"
      puts $terosYmlFile "    include_path: \"\""
      puts $terosYmlFile "    logical_name: ${lib}"
    }
  }

  puts $terosYmlFile "tool_options:"
  puts $terosYmlFile "  vivado:"
  puts $terosYmlFile "    installation_path: \"\""
  puts $terosYmlFile "    part: \"\""
  puts $terosYmlFile "    synth: \"\""
  puts $terosYmlFile "    pnr: vivado"
  puts $terosYmlFile "    jtag_freq: \"\""
  puts $terosYmlFile "    hw_target: \"\""
  puts $terosYmlFile "    linter_options_xvlog:" 
  puts $terosYmlFile "      - \"\""
  puts $terosYmlFile "    linter_options_xvhdl:" 
  puts $terosYmlFile "      - \"\""

  close $terosYmlFile
  puts "-- created teros_proj.yml file in project root"
}

# ==============================================================================
proc addSources {args srcList} {
  variable SourcesArray

  # default library work
  set defLibrary work

  # parse the library argument
  set library ""
  set args [::fwfwk::utils::parseArgValue $args "-lib" library]

  foreach src $srcList {
    # Currently Rust HDL supports VHDL only
    set srcFile [lindex $src 0]
    set srcLib  [lindex $src 2]
    set ext [file extension $srcFile]
    if { $ext == ".vhd" } {
      if { $srcLib != ""} {   # use file library
        lappend SourcesArray($srcLib) $srcFile
      } elseif { $library != ""} { # -lib if no file provided
        lappend SourcesArray($library) $srcFile
      } else { # use default tool library
        lappend SourcesArray($defLibrary) $srcFile
      }
    }
  }

}

# ==============================================================================
# dummy
# ==============================================================================
proc addGenIPs { args sources} {}

# ==============================================================================
proc closeProject {} {}

# ==============================================================================
proc packageIp {args} {}
proc addIp {args} {}

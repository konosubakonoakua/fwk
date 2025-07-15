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


namespace eval ::fwk::tool {
  # default tool flags
  variable Libraries {}
  variable Verilog ""
  variable UseVhdl2008 0

  variable TestTypes {"vunit"}
  variable PythonPath {}

  array set SourcesArray {}
  variable SourcesArray
  variable LibList {}

  variable vunitRunFile [file join ${::fwk::PrjBuildPath} vunit_run.py ]
}

# ==============================================================================
proc cleanProject {PrjBuildName} {
  variable vunitRunFile
  if { [file exists ${vunitRunFile}] } {
    file delete -force ${vunitRunFile}
  }
}

# ==============================================================================
proc createProject {PrjBuildName} {

  # set to include all OSVVM libs
  # if {[info exists ::fwk::OsvvmPath] } {
  #   set ::fwk::lib::osvvm::IncludeModule {osvvm Common DpRam UART Axi4 Axi4Lite Axi4Stream}
  # }
}

proc openProject {PrjBuildName} {}

# ==============================================================================
proc saveProject {} {
  variable SourcesArray
  variable vunitRunFile
  puts ${vunitRunFile}

  set runPy [open ${vunitRunFile} w]

  puts $runPy "#!/usr/bin/env python3"
  puts $runPy "from vunit import VUnit"
  puts $runPy "vu = VUnit.from_argv()"
  puts $runPy "vu.add_vhdl_builtins()"
  puts $runPy "vu.add_verification_components()"

  addToolLibraries

  foreach { lib sourcess } [ array get SourcesArray ] {
    if { $lib == "vunit_lib"} { continue }
    if { $lib == "osvvm"} { continue }
    puts $runPy "${lib} = vu.add_library('${lib}')"

    foreach src $sourcess {
      puts $runPy "${lib}.add_source_files('${src}')"
    }
  }
  puts $runPy "vu.main()"
  puts "-- created rub.py file $vunitRunFile "

  close $runPy
}

# ==============================================================================
# add tool libraries based on availability in the environment paths
proc addToolLibraries {} {
  variable SourcesArray
  set path ''

  # Xilinx ISE
  if { [info exists ::env(XILINX)] } {
    set path [file join $::env(XILINX) vhdl src]
    if { [file exists $path]} {
      lappend SourcesArray(unisim) $path/unisims/unisim_VCOMP.vhd
      lappend SourcesArray(unisim) $path/unisims/unisim_VPKG.vhd
      lappend SourcesArray(unimacro) $path/unimacro/unimacro_VCOMP.vhd
    }
  }

  # Xilinx Vivado
  if { [info exists ::env(XILINX_VIVADO)] } {
    set path [file join $::env(XILINX_VIVADO) data vhdl src]
    if { [file exists $path]} {
      lappend SourcesArray(unisim) $path/unisims/unisim_VCOMP.vhd
      lappend SourcesArray(unisim) $path/unisims/unisim_VPKG.vhd
      lappend SourcesArray(unimacro) $path/unimacro/unimacro_VCOMP.vhd
    }
  }


}

# ==============================================================================
proc addSources {srcDictList} {
  variable SourcesArray

  foreach srcDict $srcDictList {
    # Currently Rust HDL supports VHDL only
    set srcType [dict get $srcDict Type]
    set srcLib  [dict get $srcDict Library]
    if { $srcType == "vhdl" ||  $srcType == "vhdl2008" } {
      set srcFile [dict get $srcDict File]
      lappend SourcesArray($srcLib) $srcFile
    }
  }

}

# ==============================================================================
proc simProject {testCases} {
  variable vunitRunFile

  ::fwk::printCBM "\n> Running vunit run file"
  ::fwk::printInfo "FILE: ${vunitRunFile}"

  set cmdToRun "python ${vunitRunFile} --gtkwave-fmt ghw"
  if { [catch { eval exec >&@stdout $cmdToRun } resulttext] } {
    ::fwk::exit -2 "vunit failed:" }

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
proc wrapIP {args} {}

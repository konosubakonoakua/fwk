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
  variable SourcesArray

  addToolLibraries
}

proc openProject {PrjBuildName} {
}


# ==============================================================================
proc saveProject {} {
  variable SourcesArray
  variable vunitRunFile
  puts ${vunitRunFile}

  set runPy [open ${vunitRunFile} w]

  puts $runPy "#!/usr/bin/env python3"
  puts $runPy "from vunit import VUnit"
  puts $runPy "vu = VUnit.from_argv(compile_builtins=False)"
  puts $runPy "vu.add_vhdl_builtins()"
  puts $runPy "vu.add_verification_components()"


  foreach { lib sources } [ array get SourcesArray ] {
    if { $lib == "vunit_lib"} { continue }
    if { $lib == "osvvm"} { continue }
    puts $runPy "${lib} = vu.add_library('${lib}')"

    foreach src $sources {
      set srcPath  [lindex $src 0]
      set srcArgs  [lindex $src 1]

      puts $runPy "${lib}.add_source_files('${srcPath}')"

      # set compile flags per source
      if {[dict exists $srcArgs ghdl]} {
        set flags [dict get $srcArgs ghdl]
        foreach flag $flags {
          puts $runPy "vu.set_compile_option('ghdl.a_flags', \['$flag'\])"
        }
      }
      if {[dict exists $srcArgs modelsim]} {
        set flags [dict get $srcArgs modelsim]
        foreach flag $flags {
          puts $runPy "vu.set_compile_option('modelsim.vcom_flags', \['$flag'\])"
        }
      }
      if {[dict exists $srcArgs nvc]} {
        set flags [dict get $srcArgs nvc]
        foreach flag $flags {
          puts $runPy "vu.set_compile_option('nvc.a_flags', \['$flag'\])"
        }
      }
    }
  }

  # set global compile flags based on env variables
  if { [info exists ::env(FWK_GHDL_FLAGS)] } {
    lappend flags [split $::env(FWK_GHDL_FLAGS) " "]
    foreach flag $flags {
      puts $runPy "vu.set_compile_option('ghdl.a_flags', \['$flag'\])"
    }
  }
  if { [info exists ::env(FWK_MODELSIM_FLAGS)] } {
    lappend flags [split $::env(FWK_MODELSIM_FLAGS) " "]
    foreach flag $flags {
      puts $runPy "vu.set_compile_option('modelsim.vcom_flags', \['$flag'\])"
    }
  }
  if { [info exists ::env(FWK_NVC_FLAGS)] } {
    lappend flags [split $::env(FWK_NVC_FLAGS) " "]
    foreach flag $flags {
      puts $runPy "vu.set_compile_option('nvc.global_flags', \['$flag'\])"
    }
  }

  # run main Vunit
  puts $runPy "vu.main()"
  puts "-- created vunit file: $vunitRunFile"

  close $runPy
}

# ==============================================================================
# add tool libraries based on availability in the environment paths
proc addToolLibraries {} {
  variable SourcesArray
  set path ''

  # # Xilinx ISE
  # if { [info exists ::env(XILINX)] } {
  #   set path [file join $::env(XILINX) vhdl src]
  #   if { [file exists $path]} {
  #     lappend SourcesArray(unisim) $path/unisims/unisim_VCOMP.vhd
  #     lappend SourcesArray(unisim) $path/unisims/unisim_VPKG.vhd
  #     lappend SourcesArray(unimacro) $path/unimacro/unimacro_VCOMP.vhd
  #   }
  # }

  # # Xilinx Vivado
  # if { [info exists ::env(XILINX_VIVADO)] } {
  #   set path [file join $::env(XILINX_VIVADO) data vhdl src]
  #   if { [file exists $path]} {
  #     lappend SourcesArray(unisim) $path/unisims/unisim_VCOMP.vhd
  #     lappend SourcesArray(unisim) $path/unisims/unisim_VPKG.vhd
  #     lappend SourcesArray(unimacro) $path/unimacro/unimacro_VCOMP.vhd
  #   }
  # }


}

# ==============================================================================
proc addSources {srcDictList} {
  variable SourcesArray

  foreach srcDict $srcDictList {
    # Currently Rust HDL supports VHDL only
    set srcType [dict get $srcDict Type]
    set srcLib  [dict get $srcDict Library]
    set srcArgs ""
    if {[dict exists $srcDict ToolArgs]} {
      set srcArgs [dict get $srcDict ToolArgs]
    }
    if { $srcType == "vhdl" ||  $srcType == "vhdl2008" || $srcType == "verilog" || $srcType == "sv" } {
      # add only used in simulation or vunit
      if {[dict exists $srcDict UsedIn]} {
        set usedInList [split [dict get $srcDict UsedIn] " "]
        if { \
               [lsearch -exact $usedInList "simulation"] >= 0 || \
               [lsearch -exact $usedInList "vunit"] >= 0  \
             } {
          set srcFile [dict get $srcDict File]
          lappend SourcesArray($srcLib) [list $srcFile $srcArgs]
        }
      }

    }
  }

}

# ==============================================================================
proc simProject {testCases} {
  variable vunitRunFile

  set returnCode 0

  foreach test ${testCases} {
    set testName [dict get $test Name]
    set top  [dict get $test Top]
    set type [dict get $test Type]
    set status ""
    if { [info exists ::env(FWK_VUNIT_TEST)] } {
      set top "${top}*$::env(FWK_VUNIT_TEST)"
    } else {
      set top "${top}*"
    }

    # set xunitfilename [string map {* x} ${top}]
    set xunitfilename $testName

    ::fwk::printCBM "\n> Running vunit run file"
    ::fwk::printInfo "FILE: ${vunitRunFile}"
    ::fwk::printDivider
    puts "Test name: $testName"
    puts "Test top : $top"
    set args ""
    if { $::fwk::Simulator == "ghdl"} {
      lappend args "--gtkwave-fmt"
      lappend args "ghw"
    }

    if { [info exists ::env(FWK_VUNIT_ARGS)] } {
      set extrArgs $::env(FWK_VUNIT_ARGS)
      foreach arg [split $::env(FWK_VUNIT_ARGS) " "] {
        lappend args $arg
      }
    }

    lappend args "--xunit-xml ${xunitfilename}.xml"
    lappend args "${top}"

    set argsFlat [join $args " "]
    set cmdToRun "python ${vunitRunFile} $argsFlat"
    puts "Command  : $cmdToRun"
    ::fwk::printDivider
    if { [catch { eval exec >&@stdout $cmdToRun } resulttext] } {
      ::fwk::printError "vunit failed"
      puts $resulttext
      set status "fail"
      set returnCode -3
    } else {
      set status "success"
    }
    # update status
    set updatedTests {}
    foreach test $::fwk::src::Tests {
      if {[dict get $test Name] == $testName } {
        dict set test Status $status
      }
      lappend updatedTests $test
    }
    set ::fwk::src::Tests $updatedTests

    # copy xml files to release folder
    if {[file exists ${xunitfilename}.xml]} {
      file copy -force ${xunitfilename}.xml ${::fwk::ReleasePath}
    }
  }

  return $returnCode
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

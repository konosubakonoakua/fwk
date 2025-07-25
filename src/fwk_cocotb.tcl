## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2021-2022 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2022-07-28
# @author Andrea Bellandi <andrea.bellandi@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# Part of DESY FPGA Firmware Framework (fwk)
# cocotb simulation backend
# --------------------------------------------------------------------------- #

namespace eval ::fwk::tool {
  # default tool flags
  variable Libraries {}
  variable Verilog ""

  variable TestTypes {"cocotb"}
  variable PythonPath {}

}
# ==============================================================================
proc createProject {PrjBuildName} {
  file delete -force pythonpath.env
}

# ==============================================================================
proc buildProject {args} {
}

# ==============================================================================
proc openProject {PrjBuildName} {}

# ==============================================================================
proc closeProject {} {
}

# ==============================================================================
proc saveProject {} {
  variable TestTypes

  variable Libraries
  variable Verilog

  foreach library $Libraries {
    variable Vhdl_$library
  }

  if {[info exists ::fwk::TopLanguage] == 0} {
    set ::fwk::TopLanguage vhdl
  }

  if {[info exists ::fwk::Simulator] == 0} {
    set ::fwk::Simulator ghdl
  }

  ::fwk::printDivider
  ::fwk::printInfo "Saving project information"
  ::fwk::printDivider

  foreach test ${::fwk::src::Tests} {
    set testName [dict get $test Name]
    set top  [dict get $test Top]
    set type [dict get $test Type]

    if {[lsearch -exact $TestTypes $type] == -1 } {
      ::fwk::printInfo "Skiping test \{$test\} - not suported type $type"
      continue } ; # only hdl and cocotb types

    set test_module [dict get $test Module]
    set generics ""
    if {[dict exists $test Generics]} {
      set generics [dict get $test Generics]
    }

    set match [regexp {^([a-zA-Z0-9_]+)\.([a-zA-Z0-9_]+)$} $top totalmatch topLib top]
    if { $match == 0 } {
      set topLib $::fwk::DefLibrary
    }
    # remove top libary from the list
    set idx [lsearch $Libraries ${topLib}]
    set Libraries [lreplace $Libraries $idx $idx]

    set makefile_name Makefile_$testName

    ::fwk::printInfo "Generating ${makefile_name}"

    # puts $fp_tests "${makefile_name} [lindex $testName]"
    set library_variable Vhdl_${topLib}

    if {$::fwk::TopLanguage == "verilog" } {
      set lang "verilog"
    } else {
      set lang "vhdl"
    }
    set fp [open [file join $::fwk::WorkspacePath $makefile_name] "w"]
    puts $fp "-include=pythonpath.env"
    puts $fp "TOPLEVEL_LANG = $lang"
    puts $fp "MODULE = $test_module"
    puts $fp "TOPLEVEL = $top"
    puts $fp "SIM ?= $::fwk::Simulator"
    puts $fp "VERILOG_SOURCES += $Verilog"
    puts $fp "VHDL_SOURCES += [set $library_variable]"

    foreach library $Libraries {
      set library_variable Vhdl_$library
      puts $fp "VHDL_SOURCES_$library += [set $library_variable]"
    }

    puts $fp "VHDL_LIB_ORDER = $Libraries"
    puts $fp "WAVES = 1"
    puts $fp "RANDOM_SEED = 1234567890"
    if {[llength $test] > 1} {
      puts $fp [genericParamGenerator $top $generics]
    }

    puts $fp ""
    if {$::fwk::TopLanguage == "vhdl2008"} {
        puts $fp "ifeq (\$(SIM),ghdl)"
        puts $fp "    EXTRA_ARGS += --std=08"
        puts $fp "    SIM_ARGS += --wave=dump.ghw --vcd=dump.vcd"
        puts $fp "else ifeq (\$(SIM),nvc)"
        puts $fp "    EXTRA_ARGS += --std=08"
        puts $fp "    SIM_ARGS += --wave=dump.fst"
        puts $fp "else ifneq (\$(filter \$(SIM),ius xcelium),)"
        puts $fp "    COMPILE_ARGS += -v200x"
        puts $fp "else ifneq (\$(filter \$(SIM),questa modelsim riviera activehdl),)"
        puts $fp "    COMPILE_ARGS += -2008"
        puts $fp "endif"
    }
    if {$::fwk::TopLanguage == "vhdl"} {
        puts $fp "ifeq (\$(SIM),ghdl)"
        puts $fp "    EXTRA_ARGS += --std=93c"
        puts $fp "    SIM_ARGS += --wave=dump.ghw --vcd=dump.vcd"
        puts $fp "else ifeq (\$(SIM),nvc)"
        puts $fp "    EXTRA_ARGS += --std=93"
        puts $fp "    SIM_ARGS += --wave=dump.fst"
        puts $fp "else ifneq (\$(filter \$(SIM),ius xcelium),)"
        puts $fp "    COMPILE_ARGS += -v93"
        puts $fp "else ifneq (\$(filter \$(SIM),questa modelsim riviera activehdl),)"
        puts $fp "    COMPILE_ARGS += -93"
        puts $fp "endif"
    }
    puts $fp ""

    if {$::fwk::TopLanguage == "verilog"} {
      puts $fp "ifneq (\$(filter \$(SIM),riviera activehdl),)"
      puts $fp "    COMPILE_ARGS += -sv2k12"
      puts $fp "endif"
    }

    puts $fp "include \$(shell cocotb-config --makefiles)/Makefile.sim"
    close $fp
    ::fwk::printInfo "Saved Makefile in $::fwk::WorkspacePath $makefile_name"
  }

  variable PythonPath
  if { [info exists ::env(PYTHONPATH)] } {
    set ::env(PYTHONPATH) "[join $PythonPath :]:$::env(PYTHONPATH)"
  } else {
    set ::env(PYTHONPATH) [join $PythonPath :]
  }

  # puts $::env(PYTHONPATH)
  # Dump python path for file so it can be used in simulation
  set pythonEnvFile [open pythonpath.env w]
  puts $pythonEnvFile "$::env(PYTHONPATH):"
  close $pythonEnvFile
}

# ==============================================================================
proc genericParamGenerator {top generics} {

  set makefile_var ""
  set makefile_flag ""
  set makefile_sep ""
  set makefile_end ""

  if {$::fwk::TopLanguage == "verilog"} {
    if {[lsearch -exact {icarus} $::fwk::Simulator] >= 0} {
      set makefile_var "COMPILE_ARGS"
      set makefile_flag "-P${top}."
      set makefile_sep "="
      set makefile_end ""
    } elseif {[lsearch -exact {questa modelsim riviera activehdl} $::fwk::Simulator] >= 0} {
      set makefile_var "SIM_ARGS"
      set makefile_flag "-g"
      set makefile_sep "="
      set makefile_end ""
    } elseif {[lsearch -exact {vcs} $::fwk::Simulator] >= 0} {
      set makefile_var "COMPILE_ARGS"
      set makefile_flag "-pvalue+${top}/"
      set makefile_sep "="
      set makefile_end ""
    } elseif {[lsearch -exact {verilator} $::fwk::Simulator] >= 0} {
      set makefile_var "COMPILE_ARGS"
      set makefile_flag "-G"
      set makefile_sep "="
      set makefile_end ""
    } elseif {[lsearch -exact {ius xcelium} $::fwk::Simulator] >= 0} {
      set makefile_var "EXTRA_ARGS"
      set makefile_flag "-defparam \"${top}."
      set makefile_sep "="
      set makefile_end "\""
    }
  }

  if {$::fwk::TopLanguage == "vhdl" ||  $::fwk::TopLanguage == "vhdl2008" } {
    if { [lsearch -exact {ghdl questa modelsim riviera activehdl nvc} $::fwk::Simulator] >= 0 } {
      set makefile_var "SIM_ARGS"
      set makefile_flag "-g"
      set makefile_sep "="
      set makefile_end ""
    } elseif {[lsearch -exact {ius xcelium} $::fwk::Simulator] >= 0} {
      set makefile_var "SIM_ARGS"
      set makefile_flag "-generic \"${top}:"
      set makefile_sep "=>"
      set makefile_end "\""
    }
  }

  set params_line "$makefile_var +="
  foreach {param_name param_value} $generics {
    append params_line " ${makefile_flag}${param_name}"
    append params_line "${makefile_sep}${param_value}${makefile_end}"
  }

  return $params_line
}

# ==============================================================================
proc addSources {srcDictList} {

  variable PythonPath
  variable Libraries
  variable Verilog
  variable UseVhdl2008

  foreach srcDict $srcDictList {
    # Currently GHDL HDL supports VHDL only
    set srcType [dict get $srcDict Type]
    set srcLib  [dict get $srcDict Library]

    if {$srcType == "python_path" } {
      set srcPath [dict get $srcDict Path]
      puts "----- addiong python path\n$srcPath"
      lappend PythonPath ${srcPath}
    }

    if { $srcType == "vhdl" ||  $srcType == "vhdl2008" } {
      set srcFile [dict get $srcDict File]
      variable Vhdl_${srcLib}
      lappend Vhdl_${srcLib} $srcFile
      if {[lsearch -exact $Libraries $srcLib] < 0} {
        lappend Libraries $srcLib
      }
    } elseif { $srcType == "verilog" || $srcType == "sv" } {
      set srcFile [dict get $srcDict File]
      lappend Verliog $srcFile
      if {[lsearch -exact $Libraries $srcLib] < 0} {
        lappend Libraries $srcLib
      }
    }
  }


}

# ==============================================================================
proc simProject {testCases} {

  set buildenv [open pythonpath.env r]
  set variable [read -nonewline $buildenv]
  close $buildenv
  set ::env(PYTHONPATH) $variable

  set returnCode 0

  foreach test ${testCases} {
    set testName [dict get $test Name]
    set top  [dict get $test Top]
    set type [dict get $test Type]
    set status ""

    set makefile_name Makefile_$testName

    ::fwk::printCBM "\n> Running $testName : ${makefile_name}\n"
    ::fwk::printInfo "FILE: $makefile_name"

    set cmdToRun "make -f $makefile_name"
    if { [catch { eval exec >&@stdout $cmdToRun } resulttext] } {
      ::fwk::printError "cocotb failed:"
      puts $resulttext
      set status "fail"
      set returnCode -3
    } else {
      set status "success"
    }

    if {[file exists results.xml]} {
      ::fwk::releaseFile results.xml $testName
      file copy -force results.xml $testName.xml
      file copy -force $testName.xml ${::fwk::ReleasePath}
    }
    if {[file exists dump.vcd]} {
      ::fwk::releaseFile dump.vcd $testName
      file copy -force dump.vcd $testName.vcd
    }
    if {[file exists dump.ghw]} {
      ::fwk::releaseFile dump.ghw $testName
      file copy -force dump.ghw $testName.ghw
    }
    if {[file exists dump.fst]} {
      ::fwfwk::releaseFile dump.fst $testName
      file copy -force dump.fst $testName.fst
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
  }
  return $returnCode
}

# ==============================================================================
# dummy
# ==============================================================================

# ==============================================================================
proc cleanProject {PrjBuildName} {}

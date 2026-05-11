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

namespace eval ::fwk::tool {
  # default library name - if not specified
  variable defLibrary "defaultlib"
  # default tool flags
  variable Flags {-fsynopsys -fexplicit}
  variable TestTypes {"hdl" "cocotb"}

}

# ==============================================================================
proc cleanProject {PrjBuildName} {
  # if { [file exists ${::fwk::ProjectPath}/vhdl_ls.toml] } {
  #   file delete -force ${::fwk::ProjectPath}/vhdl_ls.toml
  # }
}

# ==============================================================================
proc createProject {PrjBuildName} {
  variable SourcesArray
  array set SourcesArray {}
  set SourcesArray(0,LibIdx) 0

  addToolLibraries

}

# ==============================================================================
proc closeProject {} {}

# ==============================================================================
proc saveProject {} {
  variable defLibrary
  variable TestTypes
  set TestsList {}

  foreach test ${::fwk::src::Tests} {
    set type [dict get $test Type]
    if {[lsearch -exact $TestTypes $type] == -1 } {
      ::fwk::printInfo "Skiping test \{$test\} - not suported type $type"
      continue} ; # only hdl and cocotb types
    lappend TestsList $test
  }


  # ghdl uses Tcl just to crate cmake file sim is run using make
  # no tcl in sum process, all set sim commands should be here
  ::fwk::setSim

  variable SourcesArray
  variable Flags

  # select and check ghdl if variable set
  if { [info exists ::env(GHDL)] } {
    set GHDL $::env(GHDL)
  } else {
    set GHDL "ghdl"
  }
  if { [catch { eval exec "${GHDL} --version" } resulttext] } {
    ::fwk::printError "ghdl failed. $resulttext"
    ::fwk::exit -2
  }
  set ghdl_llvm_version 0
  if {[regexp {.*llvm.*} $resulttext totalmatch]} {
    set ghdl_llvm_version 1
  }

  set synthLib $defLibrary
  set ghdlFlags ""
  # sort array and create sorted list
  foreach {key value} [array get SourcesArray] {
    set curId  [lindex [split $key ,] 0]
    set curKey [lindex [split $key ,] 1]
    lappend libList [list $curId $curKey $value]
  }
  set libListSorted [lsort -integer -index 0 $libList]
  set depLibs {}

  set CMakeListFile [open ${::fwk::PrjBuildPath}/CMakeLists.txt w]

  puts $CMakeListFile "cmake_minimum_required(VERSION 3.3)"
  # puts $CMakeListFile "cmake_minimum_required(VERSION 3.21)"
  # Set the project name
  puts $CMakeListFile "project (${::fwk::PrjBuildName} NONE)"
  puts $CMakeListFile "enable_testing()"
  puts $CMakeListFile "string(ASCII 27 Esc)"; # set to get colors

  # get flags and tool options
  # set ghdlFlags ""
  if { [info exists ::env(FWK_GHDL_FLAGS)] } {
    lappend Flags [split $::env(FWK_GHDL_FLAGS) " "]
  }
  # set ghdlLibDirOpt ""
  if { [info exists ::env(FWK_GHDL_LIBS)] } {
    set ghdlLibs [split $::env(FWK_GHDL_LIBS) ":"]
    foreach lib $ghdlLibs {
      lappend Flags "-P$lib"
    }
  }

  switch [string tolower $::fwk::TopLanguage] {
    "vhdl" {
      set Flags [linsert $Flags 0 "--std=93c"]
    }
    "vhdl2008" {
      set Flags [linsert $Flags 0 "--std=08"]
    }
    default {
      set Flags [linsert $Flags 0 "--std=93c"]
    }
  }
  #-- generate deps tree
  foreach element $libListSorted {
    set curId    [lindex $element 0]
    set lib      [lindex $element 1]
    set sourcess [lindex $element 2]
    if {$curId == 0} { continue }
    set workDir ${::fwk::PrjBuildPath}/${lib}
    file mkdir $workDir
    foreach src $sourcess {
      set srcPath  [lindex $src 0]
      set srcStd   [lindex $src 1]
      set fileName [file rootname [file tail $srcPath]]
      set ghdlFlags [join $Flags " "]
      set cmdToRun "${GHDL} -i $ghdlFlags --work=${lib} --workdir=${workDir} ${srcPath}"
      if { [catch { eval exec >&@stdout "$cmdToRun" } resulttext] } {
        ::fwk::printError "ghdl failed."
        ::fwk::exit -2
      }
    }
    lappend Flags "-P${workDir}"
  }

  # --------------------------------------------------------
  # generate Depedency makefile
  set dependences {}
  if { $ghdl_llvm_version == 0 } {
    ::fwk::printWarning "Using GHDL non LLVM version. Use LLVM version for depedency feature."
  } else {
    foreach test ${TestsList} {
      set top [dict get $test Top]
      set match [regexp {^([a-zA-Z0-9_]+)\.([a-zA-Z0-9_]+)$} $top totalmatch testLib top]
      if { $match == 0 } {
        set testLib $defLibrary
      }
      ::fwk::printDivider
      ::fwk::printInfo "ghdl generate depedencies file"
      set ghdlFlags [join $Flags " "]
      set cmdToRun "${GHDL} --gen-depends $ghdlFlags --work=${testLib} --workdir=${::fwk::PrjBuildPath}/${testLib} $top > gen_deps.mk"
      puts $cmdToRun
      ::fwk::printDivider
      if { [catch { eval exec >&@stderr "$cmdToRun" } resulttext] } {
        ::fwk::printError "ghdl failed. $resulttext"
        ::fwk::exit -2
      }

      set depsFile [open gen_deps.mk]
      set depsContent [read $depsFile]
      close $depsFile

      set depsList ""
      set match [regexp  {Files dependences(.*)} $depsContent totalmatch depsList]
      set depsList [split $depsList "\n"]
      set target ""
      set tdep ""
      foreach dep $depsList {
        regexp  {(.*): (.*)} $dep totalmatch target tdep
        if { $target != ""} {
          lappend dependences [list $target $tdep]
        }
      }
    }
  }

  # --------------------------------------------------------
  # Generate Makfile to compile Sources in libraries properly ordered
  set outFiles {}
  foreach element $libListSorted {
    set curId    [lindex $element 0]
    set lib      [lindex $element 1]
    set sourcess [lindex $element 2]
    if {$curId == 0} { continue }
    set varName "VHDL_SRC_[string toupper $lib]"
    set outVarName "VHDL_[string toupper $lib]_OUT"
    set workDir [file join ${::fwk::PrjBuildPath} ${lib}]
    file delete -force $workDir
    file mkdir $workDir
    # puts $CMakeListFile "add_subdirectory(${lib} ${workDir})"
    # if { [llength $depLibs] > 0 } {
    #   puts "$depLibs : [llength $depLibs]"
    #   puts $CMakeListFile "add_dependencies(library_${lib} ${depLibs})"
    # }
    # set CMakeLibListFile [open ${workDir}/CMakeLists.txt w]
    # puts $CMakeLibListFile "cmake_minimum_required(VERSION 3.3)"
    # Set the project name
    set outFiles {}

    foreach src $sourcess {
      set srcPath  [lindex $src 0]
      set srcArgs  [lindex $src 1]
      set ghdlFlags [concat $ghdlFlags $srcArgs ]
      set fileName [file rootname [file tail $srcPath]]
      set outFile "${workDir}/$fileName.o"
      if {[lsearch -index 0 $dependences $outFile] >= 0} {
        if {[lsearch $outFiles $outFile] >= 0} {continue; }
        lappend outFiles $outFile
        set deps [lindex [lsearch -index 0 -inline $dependences $outFile] 1]
        puts $CMakeListFile "list (APPEND \"$outVarName\" \"$outFile\" )"
        puts $CMakeListFile "list (APPEND \"OUT_FILES\" \"$outFile\" )"
        puts $CMakeListFile "add_custom_command("
        puts $CMakeListFile "    OUTPUT  $outFile"
        puts $CMakeListFile "    COMMAND ${GHDL} -a $ghdlFlags --work=${lib} --workdir=${workDir} ${srcPath}"
        puts $CMakeListFile "    DEPENDS $deps"
        puts $CMakeListFile "    DEPENDS $srcPath"
        puts $CMakeListFile "    COMMENT \"Analyze\$\{Esc\}\[33m ${lib} \$\{Esc\}\[m$srcPath\""
        puts $CMakeListFile "    VERBATIM"
        puts $CMakeListFile ")"
      }
    }
    puts $CMakeListFile "add_custom_target(library_$lib DEPENDS \$\{$outVarName\} )"
    # close $CMakeLibListFile
    # puts "-- created CMakeList.txt file in project build $workDir"
    lappend depLibs "library_$lib"
  }

  set idx 0
  foreach test ${TestsList} {
    set testName [dict get $test Name]
    set top  [dict get $test Top]
    set type [dict get $test Type]

    set simFlags ""
    if {[dict exists $test ToolArgs ghdl]} {
      set simFlags [dict get $test ToolArgs ghdl]
    }

    set simStopTime ""
    if {[dict exists $test Time]} {
      set simStopTime "--stop-time=[dict get $test Time]"
    }

    set generics ""
    if {[dict exists $test Generics]} {
      set generics [dict get $test Generics]
    }
    set ghdlGenerics ""
    foreach {generic value} $generics {
      set ghdlGenerics "${ghdlGenerics} -g${generic}=${value}"
    }
    # Get top library based on regexp
    set match [regexp {^([a-zA-Z0-9_]+)\.([a-zA-Z0-9_]+)$} $top totalmatch testLib top]
    if { $match == 0 } {
      set testLib $defLibrary
    }
    puts $CMakeListFile "message(STATUS \"Elaborate: $test in ${testLib}\")"
    puts $CMakeListFile "list (APPEND TEST_EX \"$testName\" )"
    puts $CMakeListFile "add_custom_command("
    puts $CMakeListFile "    OUTPUT  $testName"
    puts $CMakeListFile "    COMMAND ${GHDL} -e $ghdlFlags --work=${testLib} --workdir=[file join ${::fwk::PrjBuildPath} ${testLib}] $top"
    puts $CMakeListFile "    DEPENDS \$\{OUT_FILES\}"
    puts $CMakeListFile "    VERBATIM"
    puts $CMakeListFile "    COMMENT \"\${Esc}\[32mElaboarate $testName\""
    puts $CMakeListFile ")"

    if { $type == "cocotb" } {

      set module [dict get $test Module]
      set cmdToRun "cocotb-config --lib-name-path vpi ghdl"
      if { [catch { eval exec "$cmdToRun" } cocotblibPath] } {::fwk::printError "cocotb failed: ${cocotblibPath}."; ::fwk::exit -2}
      set cmdToRun "cocotb-config --libpython"
      if { [catch { eval exec "$cmdToRun" } cocotblibPy] } {::fwk::printError "cocotb failed: ${cocotblibPy}."; ::fwk::exit -2}
      puts $CMakeListFile "message(STATUS \"Test case: ${module} ${generics}\")"
      puts $CMakeListFile "add_test(NAME $testName"
      puts $CMakeListFile "  COMMAND ${GHDL} -r $ghdlFlags --workdir=${::fwk::PrjBuildPath} ${top} ${ghdlGenerics} ${simFlags} --assert-level=error --wave=${testName}.ghw --vcd=${testName}.vcd --vpi=$cocotblibPath"
      puts $CMakeListFile ")"
      puts $CMakeListFile "set(TEST_ENV"
      puts $CMakeListFile "\"MODULE=$module\""
      puts $CMakeListFile "\"TOPLEVEL=$top\""
      puts $CMakeListFile "\"TOPLEVEL_LANG=vhdl\""
      puts $CMakeListFile "\"COCOTB_RESULTS_FILE=${testName}.xml\""
      puts $CMakeListFile "\"LIBPYTHON_LOC=$cocotblibPy\""
      puts $CMakeListFile "\"PYTHONPATH=$::env(PYTHONPATH)\""
      puts $CMakeListFile "\"COCOTB_ANSI_OUTPUT=1\""
      puts $CMakeListFile ")"
      puts $CMakeListFile "set_tests_properties($testName PROPERTIES ENVIRONMENT \"\$\{TEST_ENV\}\")"
      # Using PASS_REGULAR_EXPRESSION ensures that we detect early failures that prevents cocotb
      # from printing the usual status information
      puts $CMakeListFile "set_tests_properties($testName PROPERTIES PASS_REGULAR_EXPRESSION \"TESTS=\[0-9\]+ PASS=\[0-9\]+ FAIL=0 SKIP=\[0-9\]+;No tests were discovered\")"

      puts $CMakeListFile "set_tests_properties($testName PROPERTIES ATTACHED_FILES ${testName}.xml)"
    } else {
      puts $CMakeListFile "add_test(NAME $testName"
      puts $CMakeListFile "  COMMAND ${GHDL} -r $ghdlFlags --workdir=${::fwk::PrjBuildPath} $top ${ghdlGenerics} $simStopTime ${simFlags} --assert-level=error --wave=${testName}.ghw --vcd=${testName}.vcd"
      puts $CMakeListFile ")"
    }
    set match [regexp {^([a-zA-Z0-9_]+)\.([a-zA-Z0-9_]+)$} $test totalmatch synthLib top]
  }

  puts $CMakeListFile "add_custom_target(${::fwk::ProjectName}_${::fwk::ProjectConf}_elab DEPENDS \$\{TEST_EX\})"

  # if { $match == 0 } {
  #   set synthLib $defLibrary
  # }
  # puts $CMakeListFile "add_custom_target(${::fwk::src::Top}_synth COMMAND ghdl -e -fsynopsys $ghdlFlags $ghdlLibDirOpt --work=${synthLib} --workdir=${::fwk::PrjBuildPath}/${synthLib} $::fwk::src::Top DEPENDS $depLibs)"
  puts $CMakeListFile "add_custom_target(${::fwk::ProjectName}_${::fwk::ProjectConf}_synth"
  puts $CMakeListFile "  COMMAND ${GHDL} --synth $ghdlFlags --work=${synthLib} --workdir=${::fwk::PrjBuildPath}/${synthLib} $::fwk::src::Top > ${::fwk::src::Top}_synth.vhd"
  puts $CMakeListFile "  DEPENDS \$\{OUT_FILES\}"
  puts $CMakeListFile ")"

  close $CMakeListFile
  ::fwk::printInfo "-- created CMakeList.txt file in project build $::fwk::PrjBuildPath"
}

# ==============================================================================
# add tool libraries based on availability in the environment paths
proc addToolLibraries {} {
  variable SourcesArray
  set path ''

  # Xilinx ISE
  # if { [info exists ::env(XILINX)] } {
  #   set path "$::env(XILINX)/vhdl/src"
  #   if { [file exists $path]} {
  #     set idx [findLibIndex unisim]
  #     lappend SourcesArray($idx,unisim) $path/unisims/unisim_VCOMP.vhd
  #     lappend SourcesArray($idx,unisim) $path/unisims/unisim_VPKG.vhd
  #     set idx [findLibIndex unimacro]
  #     lappend SourcesArray($idx,unimacro) $path/unimacro/unimacro_VCOMP.vhd
  #   }
  # }

  # # Xilinx Vivado
  # if { [info exists ::env(XILINX_VIVADO)] } {
  #   set path "$::env(XILINX_VIVADO)/data/vhdl/src"
  #   if { [file exists $path]} {
  #     set idx [findLibIndex unisim]
  #     lappend SourcesArray($idx,unisim) $path/unisims/unisim_VCOMP.vhd
  #     lappend SourcesArray($idx,unisim) $path/unisims/unisim_VPKG.vhd
  #     set idx [findLibIndex unimacro]
  #     lappend SourcesArray($idx,unimacro) $path/unimacro/unimacro_VCOMP.vhd
  #   }
  # }

  # if { [file exists $path]} {
  #   puts "Found $path"
  #   foreach library [glob -directory $path -tails -types d *] {
  #     #puts $library
  #     set files [concat [glob -directory ${path}/${library} -nocomplain -types f *.vhd]]
  #     foreach libFile $files {
  #       lappend SourcesArray($library) $libFile
  #     }
  #   }
  # }
}

# ==============================================================================
proc addSources {srcDictList} {
  variable SourcesArray

  foreach srcDict $srcDictList {
    # Currently GHDL HDL supports VHDL only
    set srcType [dict get $srcDict Type]
    set srcLib  [dict get $srcDict Library]
    set srcArgs ""

    set usedIn  [dict get $srcDict UsedIn]
    # check used in - for now exclude vunit - need exact libs order - or deps tree in ghdl,
    # vunit sources handled only by vunit TODO: make it better
    if {[lsearch -exact $usedIn "vunit"] >= 0 || $usedIn == "vunit"} {continue}

    if {[dict exists $srcDict ToolArgs ghdl]} {
      set srcArgs [dict get $srcDict ToolArgs ghdl]
    }
    if {$srcType == "python_path" } {
      set srcPath [dict get $srcDict Path]
      puts "----- addiong python path\n$srcPath"
      if { [info exists ::env(PYTHONPATH)] } {
        set ::env(PYTHONPATH) "${srcPath}:$::env(PYTHONPATH)"
      } else {
        set ::env(PYTHONPATH) ${srcPath}
      }
    }
    if { $srcType == "vhdl" ||  $srcType == "vhdl2008" } {
      set srcFile [dict get $srcDict File]
      set idx [findLibIndex $srcLib]
      lappend SourcesArray($idx,$srcLib) [list $srcFile $srcArgs]
    }
  }
}

# ==============================================================================
proc findLibIndex {library} {
  variable SourcesArray
  foreach {key value} [array get SourcesArray] {
    set curId  [lindex [split $key ,] 0]
    set curKey [lindex [split $key ,] 1]
    if {$curKey == $library} {
      return $curId
    }
  }
  # if not found, add index based on current lib cnt
  incr SourcesArray(0,LibIdx)
  return $SourcesArray(0,LibIdx)
}
# ==============================================================================
proc simProject {} {

}

# ==============================================================================
# dummy
proc addGenIPs { args sources} {}
proc wrapIP {args} {}

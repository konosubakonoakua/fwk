## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2023 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2023-01-10
# @author Seyed Nima Omidsajedi <nima.sajedi@desy.de>
# --------------------------------------------------------------------------- #
# @brief#
# Part of DESY FPGA Firmware Framework (fwk)
# contains procedures for Xilinx Vitis HLS creation and build
# --------------------------------------------------------------------------- #

proc cleanProject {} {

  puts "QEWQEQWEWQEQWEQEWQEWQEQWEWQEWQEWQQEWQEQWEWQEQWEQEWQEWQEQWEWQEWQEWQQEWQEQWEWQEQWEQEWQEWQEQWEWQEWQEWQQEWQEQWEWQEQWEQEWQEWQEQWEWQEWQEWQQEWQEQWEWQEQWEQEWQEWQEQWEWQEWQEWQ"
  ::fwfwk::printCBM "Clean project and exported RTL code for IP prior to Synthesis"
  # delete existing project files if existing
  set curFile "${::fwfwk::PrjBuildPath}"
  if { [ file exists $curFile ] } {
    file delete -force $curFile
  }
}

# ==============================================================================
proc createProject {} { 
  # Open an existing project, or create one if project does not exist.
  ::fwfwk::printInfo "Create Project from fwfwk_vitis_hls.tcl, createProject proc"
  open_project $::fwfwk::PrjBuildName

  ::fwfwk::printInfo "Set Top Function"
  set_top $::fwfwk::HlsTopFunction
  
  ::fwfwk::printInfo "Create Solution"
  open_solution $::fwfwk::HlsSolution
  
  ::fwfwk::printInfo "Set FPGA Part"
  set_part $::fwfwk::HlsPart
  
  ::fwfwk::printInfo "Set Clock period (ns)"
  create_clock -period $::fwfwk::HlsClock -name default
  
  ::fwfwk::printInfo "Set Clock uncertainty"
  set_clock_uncertainty $::fwfwk::HlsClockUncertainty
  
  foreach src $::fwfwk::HlsSources {
    set path [lindex $src 0]
    set type [lindex $src 1]
    if { $type == "sources"} {
      ::fwfwk::printInfo "Add Top Module (HLS code for IP)"
      add_files $path/$::fwfwk::HlsTop
    }
    if { $type == "testbench"} {
      ::fwfwk::printInfo "Add related Testbench"
      add_files -tb $path/$::fwfwk::HlsTestbench
    }
  }
  
}


# ==============================================================================
proc openProject {} {
  if { ! [ file exists $::fwfwk::WorkspacePath ] } {
    ## project folder isn't there, recreate it.
    ::fwfwk::printError "Project ${::fwfwk::PrjBuildName} not found. Use create command to recreate it."
    ::fwfwk::exit -1
  }
  
  open_project $::fwfwk::PrjBuildName
}

# ==============================================================================
proc closeProject {} {

}

# ==============================================================================
proc saveProject {} {}

# ==============================================================================
proc addSources {args srcList} {}

# ==============================================================================
proc csimProject {} {
  global hls_Headers
  variable c_src
  
  foreach src $::fwfwk::HlsSources {
    set path [lindex $src 0]
    set type [lindex $src 1]
    if { $type == "sources"} {
      ::fwfwk::printInfo "Compile Top Module ..."
      lappend c_src $path/$::fwfwk::HlsTop
    }
    if { $type == "testbench"} {
      ::fwfwk::printInfo "Compile Testbench ..."
      lappend c_src $path/$::fwfwk::HlsTestbench
    }
  }
  
  eval exec g++ $c_src -o $::fwfwk::PrjCmpPath/result -fPIC -O3  -lm -std=c++14 -Wno-unused-result -I "$hls_Headers/include" -D__SIM_FPO__ -D__SIM_OPENCV__ -D__SIM_FFT__ -D__SIM_FIR__ -D__SIM_DDS__ -D__DSP48E1__ -g
  
  ::fwfwk::printInfo "Compiled result located at: $::fwfwk::PrjCmpPath/result.o"
  ::fwfwk::printInfo "Compiled result:\n"
  cd $::fwfwk::PrjCmpPath
  puts [exec ./result]
 
}
# ==============================================================================
proc synthesisProject {} {
  
  cd $::fwfwk::PrjPath
  
  # Open an existing project, or create one if project does not exist.
  ::fwfwk::printInfo "Open project"
  open_project $::fwfwk::PrjBuildName

  ::fwfwk::printInfo "Set Top Function"
  set_top $::fwfwk::HlsTopFunction
  
  ::fwfwk::printInfo "Create Solution"
  open_solution $::fwfwk::HlsSolution
  
  ::fwfwk::printInfo "Set FPGA Part"
  set_part $::fwfwk::HlsPart
  
  ::fwfwk::printInfo "Set Clock period (ns)"
  create_clock -period $::fwfwk::HlsClock -name default
  
  ::fwfwk::printInfo "Set Clock uncertainty"
  set_clock_uncertainty $::fwfwk::HlsClockUncertainty
  
  foreach src $::fwfwk::HlsSources {
    set path [lindex $src 0]
    set type [lindex $src 1]
    if { $type == "sources"} {
      ::fwfwk::printInfo "Add Top Module (HLS code for IP)"
      add_files $path/$::fwfwk::HlsTop
      ::fwfwk::printInfo "IP source dir added: $path"
    }
    if { $type == "testbench"} {
      ::fwfwk::printInfo "Add related Testbench"
      add_files -tb $path/$::fwfwk::HlsTestbench
    }
  }
  
  ::fwfwk::printInfo "Synthesizes Vitis HLS project for the active solution"
  csynth_design
  
  ::fwfwk::printInfo "Export and packages the generated RTL code as a packaged IP"
  export_design -format ip_catalog -rtl VHDL -output $::fwfwk::ProjectPath/out/$::fwfwk::PrjBuildName
  
  ::fwfwk::printCBM "Exported HLS IP located at: $::fwfwk::ProjectPath/out/$::fwfwk::PrjBuildName"
}

# ==============================================================================
proc startProjectGui {} {}
# ==============================================================================
proc buildProject {args} {}
# ==============================================================================
proc exportOut {} {}

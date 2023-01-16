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

# ==============================================================================
proc testProject {} {
}

# ==============================================================================
proc cleanProject {} {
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
  set_part {xczu9eg-ffvb1156-2-e}
  
  ::fwfwk::printInfo "Set Clock period (ns)"
  create_clock -period 10 -name default
  
  ::fwfwk::printInfo "Set Clock uncertainty"
  set_clock_uncertainty 12.5%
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
proc addSources {args srcList} {
  foreach src $srcList {
    set path [lindex $src 0]
    set type [lindex $src 1]
    if { $type == "sources"} {
      ::fwfwk::printInfo "Add Top Module (HLS code for IP)"
      add_files $path/$::fwfwk::HlsTop
      ::fwfwk::printInfo "IP source dir added: $path"
    }
    if { $type == "testbench"} {
      ::fwfwk::printInfo "Add TestBench"
      add_files -tb $path/$::fwfwk::HlsTestbench
      ::fwfwk::printInfo "IP testbench dir added: $path"
    }
  }
}

# ==============================================================================
proc buildProject {args} {

  setws -switch ${::fwfwk::WorkspacePath}

  platform active ${::fwfwk::PlatformName}
  domain active {app_domain}

  if {[set result [catch {eval \
                            app build -name ${::fwfwk::AppName}
  } resulttext]]} {
    puts ""
    ::fwfwk::printError "$resulttext"
    ::fwfwk::exit -2
  }
  puts ""
  ::fwfwk::printCBM "== Report Application and its Domain =="

  set app_report [app report -name ${::fwfwk::AppName}]
  set domain_report [domain report -name app_domain]
  puts $app_report
  puts $domain_report
}

# ==============================================================================
proc exportOut {} {
  ::fwfwk::printInfo "Copy elf file of the project to artifacts out"
  puts "from:  ${::fwfwk::WorkspacePath}/${::fwfwk::AppName}/Debug/${::fwfwk::AppName}.elf"
  puts "to  :  $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::AppName}.elf"

  if { [catch {file copy -force \
                 ${::fwfwk::WorkspacePath}/${::fwfwk::AppName}/Debug/${::fwfwk::AppName}.elf \
                 $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::AppName}.elf} resulttext ] } {
    puts ""
    ::fwfwk::printError "$resulttext"
    ::fwfwk::printInfo "For more information check the project build log !"

    ::fwfwk::exit -2
  }
}

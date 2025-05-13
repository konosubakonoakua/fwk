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
# @date 2023-05-09
# @author Pascal Grafe
# --------------------------------------------------------------------------- #
# @brief#
# Part of DESY FPGA Firmware Framework (fwk)
# contains procedures for Microsemi Libero creation and buidl
# --------------------------------------------------------------------------- #

proc addSources {srcDictList} {

  foreach srcDict $srcDictList {
    set srcFile   [dict get $srcDict File]
    set srcType   [dict get $srcDict Type]
    set srcLib    [dict get $srcDict Library]
    if { $srcType == "vhdl" | \
           $srcType == "vhdl2008" | \
           $srcType == "sv" | \
           $srcType == "verilog"} {
      set srcType hdl_source
    }
    add_library -library $srcLib

    if {[set result [catch [create_links -$srcType $srcFile -library $srcLib] resulttext]]} {
      ::fwk::printDivider
      ::fwk::utils::cprint $resulttext {"ERROR" -fg red -style bright}
      ::fwk::printError "Create_links failed for: $srcFile"
      ::fwk::exit -2
    }
  }
}

#proc addToolLibraries {} {}

proc buildProject {args} {
  clean_tool -name {SYNTHESIZE}
  run_tool -name {SYNTHESIZE}

  clean_tool -name {COMPILE}
  clean_tool -name {PLACEROUTE}
  clean_tool -name {VERIFYTIMING}
  clean_tool -name {VERIFYPOWER}
  clean_tool -name {EXPORTSDF}
  clean_tool -name {GENERATEPROGRAMMINGDATA}
  clean_tool -name {GENERATEPROGRAMMINGFILE}

  run_tool -name {COMPILE}
  run_tool -name {PLACEROUTE}

  project_settings -hdl {VHDL}
  run_tool -name {EXPORTSDF}
  project_settings -hdl {VERILOG}
  run_tool -name {EXPORTSDF}

  run_tool -name {VERIFYTIMING}
  run_tool -name {VERIFYPOWER}

  run_tool -name {GENERATEPROGRAMMINGDATA}
  run_tool -name {GENERATEPROGRAMMINGFILE}
}


proc cleanProject {} {
}

proc createProject {} {
  file delete -force $::fwk::PrjBuildName

  new_project \
    -name "$::fwk::PrjBuildName" \
    -location "$::fwk::PrjBuildName" \
    -family $::fwk::FamilyType \
    -die $::fwk::Die \
    -package $::fwk::Package \
    -hdl "VHDL"

  select_profile -name {Synplify Pro ME}
  select_profile -name {ModelSim ME Pro}
}

proc exportOut {} {
  export_bitstream_file \
    -file_name ${::fwk::src::Top} \
    -export_dir "$::fwk::ProjectPath/out/" \
    ${::fwk::ExportBitstreamFileOptions}

  export_prog_job \
    -job_file_name ${::fwk::src::Top} \
    -export_dir "$::fwk::ProjectPath/out/" \
    ${::fwk::ExportProgJobOptions}

  export_pin_reports \
    -export_dir "$::fwk::ProjectPath/out/" \
    ${::fwk::ExportPinReportsOptions}
}

#proc genAddIP { IpPath } {}

proc openProject {} {
  open_project -file ./$::fwk::PrjBuildName.prjx
}

proc closeProject {} {
  close_project -save 1
}

proc saveProject {} {
  save_project
}

#proc simProject {} {}

#proc startProjectGui {} {}

#proc testProject {} {}

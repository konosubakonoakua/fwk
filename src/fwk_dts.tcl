
## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2025 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2025-07-09
# @author Lukasz Butkowski <lukasz.butkowski@desy.de>
# --------------------------------------------------------------------------- #
# @brief#
# Part of DESY FPGA Firmware Framework (fwk)
# degenate device tree with the use of one of the tool method
# --------------------------------------------------------------------------- #

namespace eval ::fwk::dts {}

proc ::fwk::dts::main {} {

  # generate device tree based on tool type
  switch ${::fwk::ToolType} {
    "vitis" {
      ::fwk::dts::genXsctDeviceTree
    }
  }
}

proc ::fwk::dts::genXsctDeviceTree {} {

  ::fwk::printInfo "Generating device-tree sources..."

  set outPath  [file join ${::fwk::PrjBuildPath} ${::fwk::PrjBuildName}.dts]

  if {[info exists ::env(FWK_DTS_XLNX_REPO_PATH)]} {
    set path [file join ${::fwk::ProjectPath} $::env(FWK_DTS_XLNX_REPO_PATH)]
    if { [file exists $path]} {
      set ::fwk::dts::XlnxRepoPath $path
    } elseif { [file exists $::env(FWK_DTS_XLNX_REPO_PATH)] } {
      set ::fwk::dts::XlnxRepoPath $::env(FWK_DTS_XLNX_REPO_PATH)
    }
  }
  if {![info exists ::fwk::dts::XlnxRepoPath]} {
    set ::fwk::dts::XlnxRepoPath ""
  }
  ::fwk::printInfo "Using HW file ${::fwk::HwFile}"
  if {  $::fwk::dts::XlnxRepoPath != "" } {

    set repoPath [file join ${::fwk::ProjectPath} src device-tree-xlnx]

    hsi::open_hw_design ${::fwk::HwFile}
    ::fwk::printInfo "Repo: ${repoPath}"
    ::fwk::printInfo "Cpu: ${::fwk::CpuType}"
    hsi::set_repo_path ${repoPath}

    hsi::create_sw_design ${::fwk::ProjectName} -proc ${::fwk::CpuType} -os device_tree

    ### we can enable the dt_overlay option for dts generator but I'm not sure why we need this
    # hsi set_property CONFIG.dt_overlay true [hsi get_os]
    hsi::generate_target {dts} -dir ${outPath}
  } else {
    # internal repo
    ::fwk::printInfo "Env variable FWK_DTS_XLNX_REPO_PATH not set."
    ::fwk::printInfo "Genrate DTS with the sdtgen with internal Vitis repo."
    sdtgen set_dt_param -dir $outPath -xsa ${::fwk::HwFile}
    sdtgen generate_sdt

    ::fwk::printInfo "Genrating DTS done in: $outPath"

  }
  file copy -force $outPath ${::fwk::ReleasePath}/dts
}

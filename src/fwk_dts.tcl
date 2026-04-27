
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
    ::fwk::printInfo "ENV: variable FWK_DTS_XLNX_REPO_PATH set $::env(FWK_DTS_XLNX_REPO_PATH)"
    if {[catch {set ::fwk::dts::XlnxRepoPath \
        [::fwk::utils::resolvePath $::env(FWK_DTS_XLNX_REPO_PATH) ${::fwk::ProjectPath}]} msg]} {
      ::fwk::printError "FWK_DTS_XLNX_REPO_PATH: $msg"
      ::fwk::exit -2
    }
    set ::fwk::dts::xlnxRepoPath $::env(FWK_DTS_XLNX_REPO_PATH)
  }
  if {![info exists ::fwk::dts::XlnxRepoPath]} {
    set ::fwk::dts::XlnxRepoPath ""
  }

  if {[info exists ::env(FWK_DTS_BUILD_TOOLS_PATH)]} {
    ::fwk::printInfo "ENV: variable FWK_DTS_BUILD_TOOLS_PATH set $::env(FWK_DTS_BUILD_TOOLS_PATH)"
    if {[catch {set ::fwk::dts::BuildToolsPath \
                  [::fwk::utils::resolvePath $::env(FWK_DTS_BUILD_TOOLS_PATH) ${::fwk::ProjectPath}]} msg]} {
      ::fwk::printError "FWK_DTS_BUILD_TOOLS_PATH: $msg"
      ::fwk::exit -2
    }
  }

  if {[info exists ::env(FWK_DTS_GEN_MACHINE_CONF_PATH)]} {
    ::fwk::printInfo "ENV: variable FWK_DTS_GEN_MACHINE_CONF_PATH set $::env(FWK_DTS_GEN_MACHINE_CONF_PATH)"
    if {[catch {set ::fwk::dts::GenMachineConfPath \
        [::fwk::utils::resolvePath $::env(FWK_DTS_GEN_MACHINE_CONF_PATH) ${::fwk::ProjectPath}]} msg]} {
      ::fwk::printError "FWK_DTS_GEN_MACHINE_CONF_PATH: $msg"
      ::fwk::exit -2
    }
  }

  # proc to copy dtsi and patch generated files
  proc copyAndPatchDtsi {outPath} {
    # Copy dtsi sources (Type dtsi) into sdtgenDir before applying patches
    dict for {srcPath srcDict} $::fwk::Sources {
      if {[dict get $srcDict Type] eq "dtsi" || [dict get $srcDict Type] eq "dts"} {
        ::fwk::printInfo "Copying dtsi: $srcPath"
        file copy -force $srcPath $outPath
      }
    }

    # Apply dts_patch sources (Type dts_patch) before gen-machine-conf
    set dtsPatchFiles {}
    dict for {srcPath srcDict} $::fwk::Sources {
      if {[dict get $srcDict Type] eq "dts_patch"} {
        lappend dtsPatchFiles $srcPath
      }
    }
    if {[llength $dtsPatchFiles] > 0} {
      foreach patchFile $dtsPatchFiles {
        ::fwk::printInfo "Applying patch: $patchFile"
        if {[catch {exec patch --force -p0 -d $outPath -i $patchFile >&@stdout} resulttext]} {
          ::fwk::printError "patch failed ($patchFile): $resulttext"
          ::fwk::exit -2
        }
      }
      ::fwk::printInfo "DTS patching done."
    }
  }

  # ----------------------------------------------------------------------------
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

    copyAndPatchDtsi $outPath

  } else {
    # internal repo
    ::fwk::printInfo "Env variable FWK_DTS_XLNX_REPO_PATH not set."
    ::fwk::printInfo "Genrate System DTS with sdtgen with Vitis."
    sdtgen set_dt_param -dir $outPath -xsa ${::fwk::HwFile}
    sdtgen generate_sdt

    ::fwk::printInfo "Generating System-DTS done in: $outPath"

    # Preserve original sdtgen output outside $outPath to avoid confusing downstream tools
    set sdtgenDir [file join ${::fwk::PrjBuildPath} "sdtgen-orig"]
    if {[file exists $sdtgenDir]} { file delete -force $sdtgenDir }
    file mkdir $sdtgenDir
    # Clean up stale sdtgen-orig inside $outPath from previous runs
    set oldSdtgenDir [file join $outPath "sdtgen-orig"]
    if {[file exists $oldSdtgenDir]} { file delete -force $oldSdtgenDir }
    foreach f [glob -nocomplain [file join $outPath "*.dts"] [file join $outPath "*.dtsi"]] {
      file copy -force $f $sdtgenDir
    }
    ::fwk::printInfo "Saved original sdtgen output to: $sdtgenDir"

    copyAndPatchDtsi $outPath

    # ----------------------------------------------------------------------------
    # Run gen-machine-conf if SocFamily, buildtools path and gen-machine-conf path are all configured
    if {[info exists ::fwk::SocFamily] && [info exists ::fwk::dts::BuildToolsPath] && [info exists ::fwk::dts::GenMachineConfPath]} {
      set socFamily $::fwk::SocFamily
      set envScript [file join $::fwk::dts::BuildToolsPath environment-setup-x86_64-petalinux-linux]
      set sysroot   [file join $::fwk::dts::BuildToolsPath sysroots x86_64-petalinux-linux]
      set confOutPath [file join ${::fwk::PrjBuildPath} conf-out]
      set genOutPath  [file join ${::fwk::PrjBuildPath} gen-out]
      if {[file exists $confOutPath]} { file delete -force $confOutPath }
      if {[file exists $genOutPath]}  { file delete -force $genOutPath }
      file mkdir $confOutPath
      file mkdir $genOutPath

      # The `-myboard-sdt-seg` is currently a magic value in Vitis flow go generate the overlay version of the device tree.
      # Normally the segmentation/overlay can be set by `-g seg` but the documentation explicitly states to set this value for the machine name and use the `-g full` for the full bitstream overlay.
      set machineName "${socFamily}-myboard-sdt-seg"

      set gmcCmd "$::fwk::dts::GenMachineConfPath parse-sdt \
        --hw-description $outPath \
        --soc-family $socFamily \
        --machine-name $machineName \
        -c $confOutPath --output $genOutPath \
        --native-sysroot $sysroot -g full"

      ::fwk::printInfo "Running gen-machine-conf: $gmcCmd"
      if {[catch {exec env -i HOME=$::env(HOME) USER=$::env(USER) \
        bash --norc --noprofile -c ". $envScript && $gmcCmd" >&@stdout} resulttext]} {
        ::fwk::printError "gen-machine-conf failed: $resulttext"
        ::fwk::exit -2
      }
      ::fwk::printInfo "gen-machine-conf done. Output in: $genOutPath"

      set dtsCopySource $genOutPath

      # copy generated dts/dtsi files (not directories) back to project dts directory
      foreach f [glob -nocomplain [file join $genOutPath "*.dts"] [file join $genOutPath "*.dtsi"]] {
        if {[file isfile $f]} { file copy -force $f $outPath }
      }
    } else {
      ::fwk::printWarning "gen-machine-conf with lopper not run.\nSet SocFamily in cfg and FWK_DTS_GEN_MACHINE_CONF_PATH/FWK_DTS_BUILD_TOOLS_PATH env variables to run it."
    }

  }

  # copy DTS to release path
  set dtsRelease [file join ${::fwk::ReleasePath} dts]
  if {[file exists $dtsRelease]} {
    file delete -force $dtsRelease
  }
  if {![info exists dtsCopySource]} {
    set dtsCopySource $outPath
  }
  file copy -force $dtsCopySource $dtsRelease
  ::fwk::printInfo "DTS copied to: $dtsRelease"
}

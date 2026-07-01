## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2019-2021 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2019-12-22
# @author Lukasz Butkowski  <lukasz.butkowski@desy.de>
# --------------------------------------------------------------------------- #
# @brief#
# Part of DESY FPGA Firmware Framework (fwk)
# contains procedures for Xilinx Vivado creation and build
# --------------------------------------------------------------------------- #

# ==============================================================================
proc testProject {} {
}

# ==============================================================================
proc cleanProject {PrjBuildName} {
  # delete existing project files if existing
  set ProjExt [ list xpr data gen]
  foreach ext $ProjExt {
    set curFile "${PrjBuildName}.$ext"
    if { [ file exists $curFile ] } {
      file delete -force $curFile
    }
  }

}

# ==============================================================================
proc createProject {PrjBuildName} {
  create_project -force $PrjBuildName
  # Enable -assert flag for the default synth run. Can be disabled in
  # project.tcl in case of issues.
  set_property steps.synth_design.args.assert true [get_runs synth_1]

  ::fwk::catchHdl setIpRepos


  # puts [get_property default_lib [current_project]]
  set_property default_lib $::fwk::DefLibrary [current_project]
  ::fwk::printInfo "Setting default library to '[get_property default_lib [current_project]]'"
}

proc setIpRepos {} {

  foreach ipRepo $::fwk::IpRepoPath {
    if {[file exists $ipRepo]} {
      ::fwk::printInfo "Adding IpRepoPath: $::fwk::IpRepoPath to repo."
      set_property ip_repo_paths "[get_property IP_REPO_PATHS [current_project]] $ipRepo" [current_project]
    }
  }
  foreach ipRepo $::fwk::HlsIpRepoPath {
    if {[file exists $ipRepo]} {
      ::fwk::printInfo "Adding HlsIpRepoPath: $::fwk::HlsIpRepoPath to repo."
      set_property ip_repo_paths "[get_property IP_REPO_PATHS [current_project]] $ipRepo" [current_project]
    }
  }
  update_ip_catalog -rebuild
}

proc openProject {PrjBuildName} {

  set Prj ${PrjBuildName}.xpr
  if { ! [ file exists $Prj ] } {
    ## project file isn't there, rebuild it.
    ::fwk::printDivider
    ::fwk::printError "Project ${::fwk::PrjBuildName} not found. Use create command to recreate it."
    ::fwk::exit -1
  }
  if {[set result [catch {open_project $PrjBuildName} resulttext]]} {
    ::fwk::printWarning "Project already opened."
  }
  if {! $::fwk::GuiMode} {    # update compile order only in non GUI mode
    update_compile_order -fileset [current_fileset]
  }

}

proc startProjectGui {PrjBuildName} {
  start_gui
  # open project
  openProject $PrjBuildName
}

# ==============================================================================
proc closeProject {} {
  close_project
}

# ==============================================================================
proc saveProject {} {

  if { ${::fwk::src::Top} != ""} {
    set_property top $::fwk::src::Top [current_fileset]
    # verify that top has been set
    update_compile_order -fileset [current_fileset]
    set grepResult [::fwk::utils::grepFiles "^CRITICAL.*filemgmt 20-742" \
                      [glob [file join ${::fwk::PrjBuildPath} ${::fwk::PrjBuildName}.log]]]
    if { $grepResult != ""} {
      ::fwk::exit -1 "Cannot find top: `$::fwk::src::Top`"
    }
  } else {
    ::fwk::printWarning "No top set in top module. Using auto detection. Use setTop 'top_entity_name' in doOnInit"
  }

  set_property STEPS.WRITE_BITSTREAM.ARGS.BIN_FILE true [get_runs impl_1]

  # generate FWK moule with IPs sources
  genIpsFwkModule

}
# ==============================================================================
proc addSources {srcDictList} {

  ## Get file list
  ## add many files at ones to speedup Vivado command - recomended by vendor

  # Only File key suported by Vivado
  set srcFiles {}
  foreach srcDict $srcDictList {
    if {[dict exists $srcDict File]} {
      lappend srcFiles [dict get $srcDict File]
    }
  }

  # Suppress the [filemgmt 56-12] Warning which clutters the output for not much benefit:
  # [filemgmt 56-12] xxx cannot be added to the project because it already exists in the project, skipping this file
  set_msg_config -id {[filemgmt 56-12]} -limit 0

  # add files # TODO: optional tool args key
  # if { $args == "" } {
  if {[set result [catch {eval add_files $srcFiles} resulttext]]} {
    ::fwk::printDivider
    ::fwk::utils::cprint $resulttext {"ERROR" -fg red -style bright}
    ::fwk::printError "Vivado `add_files` failed"
    ::fwk::exit -2
  }
  # } else {
  #   if {[set result [catch {eval add_files $args $srcFiles} resulttext]]} {
  #     ::fwk::printDivider
  #     ::fwk::utils::cprint $resulttext {"ERROR" -fg red -style bright}
  #     ::fwk::printError "add_files failed"
  #     ::fwk::exit -2
  #   }
  # }
  # set files properties on already added files, remove not supported
  foreach srcDict $srcDictList {
    if {![dict exists $srcDict File]} {
      continue
    }
    set srcFile   [dict get $srcDict File]
    set srcType   [dict get $srcDict Type]
    set srcLib    [dict get $srcDict Library]
    # optional keys
    set usedIn ""
    set fileset ""
    set procOrder ""
    if {[dict exists $srcDict UsedIn]} {
      set usedInList [split [dict get $srcDict UsedIn] " "]
      foreach use $usedInList {
        if { $use == "simulation" } {
          lappend usedIn $use
        }
        if { $use == "synthesis" } {
          lappend usedIn $use
        }
        if { $use == "implementation" } {
          lappend usedIn $use
        }
        if { $use == "vunit" } {
          lappend usedIn "simulation"
        }
      }
    }
    if {[dict exists $srcDict ProcOrder]} {
      set procOrder [dict get $srcDict ProcOrder] }
    if {[dict exists $srcDict Fileset]} {
      set fileset   [dict get $srcDict Fileset] }
    # support upper and lower case in the list or different format
    switch -regexp [string tolower $srcType] {
      "^vhdl?\$" {
        set_property FILE_TYPE "VHDL" [get_files $srcFile]
        set_property LIBRARY $srcLib [get_files $srcFile]
        if { $usedIn != "" } {
          if {[string compare -nocase $usedIn "simulation"] == 0} {
            # remove the sim file from 'sources_1' to place it in proper simulation fileset
            remove_files $srcFile
            # add file to sim fileset (if $srcLib is set, create corresponding fileset; otherwise use the default sim_1)
            if { $fileset != "" }    {
              create_fileset -simset -quiet $fileset
              add_files -fileset $fileset -norecurse $srcFile
            } else {
              add_files -fileset sim_1 -norecurse $srcFile
            }
            set_property LIBRARY $srcLib [get_files $srcFile]
          }
          set_property FILE_TYPE "VHDL" [get_files $srcFile]
          set_property USED_IN $usedIn [get_files $srcFile]
        }
      }
      "^vhdl? ?(20)?08\$" {
        set_property FILE_TYPE "VHDL 2008" [get_files $srcFile]
        set_property LIBRARY $srcLib [get_files $srcFile]
        if { $usedIn != "" } {
          if {[string compare -nocase $usedIn "simulation"] == 0} {
            # remove the sim file from 'sources_1' to place it in proper simulation fileset
            remove_files $srcFile
            # add file to sim fileset (if $srcLib is set, create corresponding fileset; otherwise use the default sim_1)
            if { $fileset != "" }    {
              create_fileset -simset -quiet $fileset
              add_files -fileset $fileset -norecurse $srcFile
            } else {
              add_files -fileset sim_1 -norecurse $srcFile
            }
            set_property LIBRARY $srcLib [get_files $srcFile]
          }
          set_property FILE_TYPE "VHDL 2008" [get_files $srcFile]
          set_property USED_IN $usedIn [get_files $srcFile]
        }
      }
      "^v(erilog)?\$" {
        set_property FILE_TYPE "Verilog" [get_files $srcFile]
        set_property LIBRARY $srcLib [get_files $srcFile]
        if { $usedIn != "" } {
          if {[string compare -nocase $usedIn "simulation"] == 0} {
            # remove the sim file from 'sources_1' to place it in proper simulation fileset
            remove_files $srcFile
            # add file to sim fileset (if $srcLib is set, create corresponding fileset; otherwise use the default sim_1)
            if { $fileset != "" }    {
              create_fileset -simset -quiet $fileset
              add_files -fileset $fileset -norecurse $srcFile
            } else {
              add_files -fileset sim_1 -norecurse $srcFile
            }
            set_property LIBRARY $srcLib [get_files $srcFile]
          }
          set_property FILE_TYPE "Verilog" [get_files $srcFile]
          set_property USED_IN $usedIn [get_files $srcFile]
        }
      }
      "^systemverilog|^sv\$" {
        set_property FILE_TYPE "SystemVerilog" [get_files $srcFile]
        set_property LIBRARY $srcLib [get_files $srcFile]
        if { $usedIn != "" } {
          if {[string compare -nocase $usedIn "simulation"] == 0} {
            # remove the sim file from 'sources_1' to place it in proper simulation fileset
            remove_files $srcFile
            # add file to sim fileset (if $srcLib is set, create corresponding fileset; otherwise use the default sim_1)
            if { $fileset != "" }    {
              create_fileset -simset -quiet $fileset
              add_files -fileset $fileset -norecurse $srcFile
            } else {
              add_files -fileset sim_1 -norecurse $srcFile
            }
            set_property LIBRARY $srcLib [get_files $srcFile]
          }
          set_property FILE_TYPE "SystemVerilog" [get_files $srcFile]
          set_property USED_IN $usedIn [get_files $srcFile]
        }
      }
      "^edif\$" {
        set_property FILE_TYPE "EDIF" [get_files $srcFile]
        if { $usedIn != "" } {
          if {[string compare -nocase $usedIn "simulation"] == 0} {
            # remove the sim file from 'sources_1' to place it in proper simulation fileset
            remove_files $srcFile
            # add file to sim fileset (if $srcLib is set, create corresponding fileset; otherwise use the default sim_1)
            if { $fileset != "" }    {
              create_fileset -simset -quiet $fileset
              add_files -fileset $fileset -norecurse $srcFile
            } else {
              add_files -fileset sim_1 -norecurse $srcFile
            }
          }
          set_property FILE_TYPE "EDIF" [get_files $srcFile]
          set_property USED_IN $usedIn [get_files $srcFile]
        }
      }
      "^xdc\$" {
        remove_files $srcFile;
        # add file to constraints fileset (if $fileset is set, create corresponding fileset; otherwise use the default constrs_1)
        if { $fileset != "" }    {
          create_fileset -constrset -quiet $fileset
          add_files -fileset $fileset -norecurse $srcFile
        } else {
          add_files -fileset constrs_1 -norecurse $srcFile
        }
        set_property FILE_TYPE "XDC" [get_files $srcFile]
        if { $usedIn    != "" } { set_property USED_IN          $usedIn    [get_files $srcFile] }
        if { $procOrder != "" } { set_property PROCESSING_ORDER $procOrder [get_files $srcFile] }
      }
      "^tcl_cstr\$" {
        remove_files $srcFile;
        # add file to constraints fileset (if $srcLib is set, create corresponding fileset; otherwise use the default constrs_1)
        if { $fileset != "" }    {
          create_fileset -constrset -quiet $fileset
          add_files -fileset $fileset -norecurse $srcFile
        } else {
          add_files -fileset constrs_1 -norecurse $srcFile
        }
        set_property FILE_TYPE "TCL" [get_files $srcFile]
        if { $usedIn    != "" } { set_property USED_IN          $usedIn    [get_files $srcFile] }
        if { $procOrder != "" } { set_property PROCESSING_ORDER $procOrder [get_files $srcFile] }
      }
      "^tcl\$" {
        # first remove the Tcl script from 'sources_1' to place it in proper utils fileset
        remove_files $srcFile
        # add script to utils_1 fileset and set file properties
        if { $fileset != "" }    {
          create_fileset -quiet $fileset
          add_files -fileset $fileset -norecurse $srcFile
        } else {
          add_files -fileset utils_1 -norecurse $srcFile
        }
        set_property FILE_TYPE "TCL" [get_files $srcFile]
        # if it's a 'pre/post step' hook script, then set the corresponding run property
        switch [string tolower $usedIn] {
          "synth.pre"                 { set_property STEPS.SYNTH_DESIGN.TCL.PRE                 [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -synthesis]];      set_property USED_IN "synthesis"      [get_files $srcFile]  }
          "synth.post"                { set_property STEPS.SYNTH_DESIGN.TCL.POST                [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -synthesis]];      set_property USED_IN "synthesis"      [get_files $srcFile]  }
          "opt.pre"                   { set_property STEPS.OPT_DESIGN.TCL.PRE                   [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "opt.post"                  { set_property STEPS.OPT_DESIGN.TCL.POST                  [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "power_opt.pre"             { set_property STEPS.POWER_OPT_DESIGN.TCL.PRE             [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "power_opt.post"            { set_property STEPS.POWER_OPT_DESIGN.TCL.POST            [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "place.pre"                 { set_property STEPS.PLACE_DESIGN.TCL.PRE                 [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "place.post"                { set_property STEPS.PLACE_DESIGN.TCL.POST                [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "post_place_power_opt.pre"  { set_property STEPS.POST_PLACE_POWER_OPT_DESIGN.TCL.PRE  [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "post_place_power_opt.post" { set_property STEPS.POST_PLACE_POWER_OPT_DESIGN.TCL.POST [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "phys_opt.pre"              { set_property STEPS.PHYS_OPT_DESIGN.TCL.PRE              [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "phys_opt.post"             { set_property STEPS.PHYS_OPT_DESIGN.TCL.POST             [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "route.pre"                 { set_property STEPS.ROUTE_DESIGN.TCL.PRE                 [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "route.post"                { set_property STEPS.ROUTE_DESIGN.TCL.POST                [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "write_bitstream.pre"       { set_property STEPS.WRITE_BITSTREAM.TCL.PRE              [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "write_bitstream" [get_files $srcFile] }
          "write_bitstream.post"      { set_property STEPS.WRITE_BITSTREAM.TCL.POST             [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "write_bitstream" [get_files $srcFile] }
          default                     { ::fwk::printWarning "Found unknown 'Tcl hook' type '$usedIn' for script $srcFile. Will keep the file in utils_1 fileset, but will not set any 'pre/post step' property." }
        }
      }
      "xci" {
        ::fwk::printInfo "XCI file added: $srcFile"
        set ipName [file rootname [file tail $srcFile]]

        if {[dict exists $srcDict Generate]} {
          set genTargets [dict get $srcDict Generate]
          ::fwk::printInfo "Generate XCI IP outputs ..."
          generate_target $genTargets [get_ips $ipName]
          ::fwk::printInfo "Export XCI IP outputs ..."
          export_ip_user_files -of_objects [get_ips $ipName]
          if {![catch { create_ip_run [get_ips $ipName] } run_msg]} {
            ::fwk::printInfo "OOC run created for $ipName."
          } else {
            ::fwk::printInfo "No OOC run created for $ipName (likely sim-only or header-only IP)."
          }
        }
      }
      "vivado_bd" {
        remove_files $srcFile
        set script "source -notrace $srcFile"
        ::fwk::printInfo "Sourcing Vivado BD: $srcFile"
        set ret [::fwk::catchHdl $script]
        if { $ret != 0 && $ret != "" } {
          puts ""
          ::fwk::printError "Failed sourceing BD file: $srcFile"
          set grepResult [::fwk::utils::grepFiles "^ERROR:" [glob [file join ${::fwk::PrjBuildPath} ${::fwk::PrjBuildName}.log]]]
          puts [::fwk::utils::cgrep $grepResult "ERROR" -fg red -style bright]
          ::fwk::exit -1
        }
      }
      "vivado_tcl" {
        remove_files $srcFile
        set script "source -notrace $srcFile"
        uplevel $script
      }
      default {
        # Remove not supported file
        remove_files $srcFile
      }
    }
  }

}

# ==============================================================================
proc synthHdlProject {args} {
  # ------------------------------------------------------------------
  # compilation
  reset_run "impl_1"
  reset_run "synth_1"

  set VivadoJobs 1
  set VivadoHost ""

  if { [info exists ::env(FWK_VIVADO_JOBS)] } {
    set VivadoJobs $::env(FWK_VIVADO_JOBS)
    ::fwk::printInfo "Running Vivado SYNTHESIS ONLY with $VivadoJobs jobs. (env FWK_VIVADO_JOBS=$VivadoJobs)\n"
  } else {
    ::fwk::printWarning "No FWK_VIVADO_JOBS env variable set. Running Vivado with 1 job.\n"
  }
  if { [info exists ::env(FWK_VIVADO_HOST)] } {
    set VivadoHost "-host \{$::env(FWK_VIVADO_HOST) $VivadoJobs\}"
    ::fwk::printInfo "Running Vivado Synthesis on host: $VivadoHost\n"
  } else {
    set VivadoHost "-jobs $VivadoJobs"
  }

  if {[catch { eval launch_runs synth_1 $VivadoHost } resulttext ]} { puts $resulttext; printRunResults ; ::fwk::exit -1 }
  if {[catch { wait_on_run synth_1 } resulttext ]} { ::fwk::exit -1 }

  printRunResults
}

# ==============================================================================
proc buildProject {args} {
  # ------------------------------------------------------------------
  # compilation
  reset_run "impl_1"
  reset_run "synth_1"

  set VivadoJobs 1
  set VivadoHost ""

  if { [info exists ::env(FWK_VIVADO_JOBS)] } {
    set VivadoJobs $::env(FWK_VIVADO_JOBS)
    ::fwk::printInfo "Running Vivado with $VivadoJobs jobs. (env FWK_VIVADO_JOBS=$VivadoJobs)\n"
  } else {
    ::fwk::printWarning "No FWK_VIVADO_JOBS env variable set. Running Vivado with 1 job.\n"
  }
  if { [info exists ::env(FWK_VIVADO_HOST)] } {
    set VivadoHost "-host \{$::env(FWK_VIVADO_HOST) $VivadoJobs\}"
    ::fwk::printInfo "Running Vivado on host: $VivadoHost\n"
  } else {
    set VivadoHost "-jobs $VivadoJobs"
  }

  if {[catch { eval launch_runs synth_1 $VivadoHost } resulttext ]} { puts $resulttext; printRunResults ; ::fwk::exit -1 }
  if {[catch { wait_on_run synth_1 } resulttext ]} { ::fwk::exit -1 }

  if {[catch { eval launch_runs impl_1 $VivadoHost } resulttext ]} { puts $resulttext; printRunResults ;  ::fwk::exit -1 }
  if {[catch { wait_on_run impl_1 } resulttext ]} { ::fwk::exit -1 }

  if {[catch { eval launch_runs impl_1 -to_step write_bitstream $VivadoHost } resulttext ]} { puts $resulttext; printRunResults ;  ::fwk::exit -1 }
  wait_on_run [current_run]

  printRunResults
}

proc printRunResults {} {
  set runMessage {}
  ::fwk::printInfo "Results of the runs:"
  ::fwk::printDivider
  set runMessage {}
  # report error of run
  foreach run [get_runs] {
    set result [get_property STATUS $run]
    lappend runMessage [format "RUN: %-*s  %-*s" 27 $result 40 $run]
    set match [regexp {ERROR} $result totalmatch]
    if {1 == $match} {
      puts [::fwk::utils::cgrep $runMessage "ERROR" -fg red -style bright]
      set grepResult [::fwk::utils::grepFiles "ERROR:" [glob ${::fwk::PrjBuildPath}/${::fwk::PrjBuildName}.runs/${run}/*.log]]
      puts [::fwk::utils::cgrep $grepResult "ERROR" -fg red -style bright]
      ::fwk::exit -2
    }
  }
  foreach mes $runMessage { puts $mes }

  # check timing
  foreach run [get_runs] {
    set grepResult [::fwk::utils::grepFiles "Timing 38-282" [glob -nocomplain ${::fwk::PrjBuildPath}/${::fwk::PrjBuildName}.runs/${run}/*.vdi]]
    if { $grepResult != ""} {
      puts [::fwk::utils::cgrep $grepResult "CRITICAL WARNING" -fg yellow -style bright]
    }
  }
}

# ==============================================================================
proc packageIp { ip_folder nsTop } {
  set ipPath [file join $ip_folder [subst $${nsTop}::ModuleName]]

  ::fwk::printDivider
  ::fwk::printInfo "Creating IP in $ipPath"

  if {[catch {ipx::package_project -import_files -taxonomy /fwkModuleIP -root_dir $ipPath} msg]} {
    ::fwk::printError "$msg"
    ::fwk::exit -1
  }

  set core [ipx::current_core]

  # set nsTop ::fwk::src::${::fwk::Top}
  set VerMajor [subst $${nsTop}::VerMajor]
  set VerMinor [subst $${nsTop}::VerMinor]
  set VerPatch [subst $${nsTop}::VerPatch]

  set Vendor   [subst $${nsTop}::Vendor]
  set Name     [subst $${nsTop}::Name]
  set ModuleName  [subst $${nsTop}::ModuleName]

  set_property VERSION "${VerMajor}.${VerMinor}.${VerPatch}" $core
  set_property NAME ${ModuleName} $core
  set_property LIBRARY {fwk} $core
  set_property VENDOR $Vendor $core
  set_property SUPPORTED_FAMILIES { \
    spartan7    Production \
    artix7      Production \
    artix7l     Production \
    kintex7     Production \
    kintexuplus Production \
    virtex7     Production \
    virtexu     Production \
    virtexuplus Production \
    zynq        Production \
    zynquplus   Production \
    aspartan7   Production \
    aartix7     Production \
    azynq       Production \
    qartix7     Production \
    qkintex7    Production \
    qkintex7l   Production \
    qvirtex7    Production \
    qzynq       Production \
  } $core

  if { [info procs ${nsTop}::doOnMakeIp] > 0 } {
    ${nsTop}::doOnMakeIp
  }

  ipx::create_xgui_files $core
  ipx::update_checksums $core
  ipx::save_core $core

}


# ==============================================================================
#! create, customize, generate and add IP
proc generateIP { ipVendor ipLibrary ipName ipConfig insName } {

  create_ip -name ${ipName} -vendor ${ipVendor} -library ${ipLibrary} -module_name ${insName}
  set_property -dict $ipConfig [get_ips $insName]
  generate_target all [get_files ${::fwk::PrjBuildPath}/${::fwk::PrjBuildName}.srcs/sources_1/ip/${insName}/${insName}.xci]
  create_ip_run [get_files ${::fwk::PrjBuildPath}/${::fwk::PrjBuildName}.srcs/sources_1/ip/${insName}/${insName}.xci]

}


# ==============================================================================
#! create, customize, generate, wrap and add IP
proc wrapIP { ipVendor ipLibrary ipName ipConfig insName library} {

  ::fwk::tool::generateIP ${ipVendor} ${ipLibrary} ${ipName} ${ipConfig} ${insName}

  set ipPath ${::fwk::PrjBuildPath}/${::fwk::PrjBuildName}.gen/sources_1/ip/${insName}

  ::fwk::printInfo "INFO: Generating wrapper for '${insName}' IP and adding it to the project"

  # capture ports and mapping from the template
  set vho [open "${ipPath}/${insName}.vho" r]
  set port {}
  set map {}
  set state 0
  while { [gets $vho line] >= 0 } {
    switch $state {
      1 {
        if {[string first "(" [string trimleft $line]] != 0 && [string first "--" [string trimleft $line]] != 0} {lappend port [string tolower $line]}
        }
      2 {
        if {[string first "(" [string trimleft $line]] != 0 && [string first "--" [string trimleft $line]] != 0} {lappend map $line}
        }
    }
    if {[string first "PORT MAP (" [string trimleft $line]] == 0 || [string first "port map (" [string trimleft $line]] == 0} {set state 2} \
    elseif {[string first "PORT (" [string trimleft $line]] == 0 || [string first "port" [string trimleft $line]] == 0} {set state 1} \
    elseif {[string first ");" [string trimleft $line]] == 0} {set state 0}
  }
  close $vho

  # generate the wrapper
  set vhd [open "${ipPath}/${insName}_wrapper.vhd" w]

  puts $vhd \
{--------------------------------------------------------------------------------
--          ____  _____________  __                                           --
--         / __ \/ ____/ ___/\ \/ /                 _   _   _                 --
--        / / / / __/  \__ \  \  /                 / \ / \ / \                --
--       / /_/ / /___ ___/ /  / /               = ( M | S | K )=              --
--      /_____/_____//____/  /_/                   \_/ \_/ \_/                --
--                                                                            --
--------------------------------------------------------------------------------
--! @copyright (c) 2023 DESY
--! SPDX-License-Identifier: Apache-2.0
--------------------------------------------------------------------------------}

  puts $vhd \
"--! @date 2023-02-22
--! @author Burak Dursun <burak.dursun@desy.de>
--------------------------------------------------------------------------------
--! @brief generated wrapper for ${insName} instance
--!
--! this file is generated using the VHDL instantiation template of generated IP
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

entity ${insName}_wrapper is
  port ("

  foreach line $port {puts $vhd $line}

  puts $vhd \
"end entity ${insName}_wrapper;

architecture generated of ${insName}_wrapper is

  component ${insName} is
    port ("

  foreach line $port {puts $vhd "  $line"}

  puts $vhd \
"  end component ${insName};

begin

  ins_${insName}: ${insName}
    port map ("

  foreach line $map {puts $vhd "  $line"}

  puts $vhd \
"
end architecture generated;
"

  close $vhd

  ::fwk::addSource [namespace current] [dict create File "${ipPath}/${insName}_wrapper.vhd" Type "VHDL" Library $library]
  ::fwk::addSources [namespace current]
}

# generate FWK module with all Vivado IPs files for verification/simulation/linters
proc genIpsFwkModule {} {

  set moduleTclDir [file join ${::fwk::PrjBuildPath} ${::fwk::PrjBuildName}.fwk]
  set moduleTclFile [file join ${moduleTclDir} vivado_ips_module.tcl]
  set moduleSimTclFile [file join ${moduleTclDir} vivado_ips_module_sim.tcl]
  ::fwk::printInfo "Generate FWK module with Vivado IPs sources."

  file mkdir $moduleTclDir

  set stringList {}
  set stringListSim {}
  set glblFile [file join $::env(XILINX_VIVADO) "data/verilog/src/glbl.v"]

  lappend stringList    "addSource \[dict create File \"$glblFile\" Type \"verilog\" Library \"glbl\" UsedIn \"simulation\" \]"
  lappend stringListSim "addSource \[dict create File \"$glblFile\" Type \"verilog\" Library \"glbl\" UsedIn \"simulation\" \]"

  # TODO: this works only with no BD design -
  # with BD design collect sources after generate targes for BD - separate step or after synthesis
  set ipsNoBdList [get_ips -filter {IS_BD_CONTEXT == 0} ]
  set ipsList [get_ips]
  foreach ip $ipsList {
    if {[lsearch -exact $ipsNoBdList $ip ] >= 0} {
      ::fwk::printInfo "Generating targets for $ip."
      generate_target all $ip
    }
    ::fwk::printInfo "Getting sourcess of $ip."
    foreach src [get_files -used_in {synthesis} -compile_order sources -of_objects ${ip}] {
      set lib [get_property LIBRARY ${src}]
      set type [get_property FILE_TYPE ${src}]
      if {[string first $type {"VHDL" "VHDL 2008" "Verilog"}] >= 0} {
        lappend stringList "addSource \[dict create File \"$src\" Type \"$type\" Library \"$lib\" UsedIn \"synthesis\" Virt true\]"
      }
    }
    foreach src [get_files -used_in {simulation} -compile_order sources -of_objects ${ip}] {
      if { [string first "${ip}/sim/" $src] >= 0 } {
        set lib [get_property LIBRARY ${src}]
        set type [get_property FILE_TYPE ${src}]
        lappend stringList "addSource \[dict create File \"$src\" Type \"$type\" Library \"$lib\" UsedIn \"simulation\" Virt true\]"
        lappend stringListSim "addSource \[dict create File \"$src\" Type \"$type\" Library \"$lib\" UsedIn \"simulation\" Virt true\]"
      }
    }
  }

  # module file for LSP
  set tclFp [open $moduleTclFile w]

  puts $tclFp "setName VivadoIps"
  puts $tclFp "setInfo VENDOR AMD"
  puts $tclFp "proc doOnInit \{\} \{"

  foreach str $stringList {
    puts $tclFp $str
  }
  puts $tclFp "\}"

  close $tclFp

  ::fwk::printInfo "done with $moduleTclFile"
  # module file for Simulators - one default library

  set tclFp [open $moduleSimTclFile w]

  puts $tclFp "setName VivadoIps"
  puts $tclFp "setInfo VENDOR AMD"
  puts $tclFp "proc doOnInit \{\} \{"

  foreach str $stringListSim {
    puts $tclFp $str
  }
  puts $tclFp "\}"

  close $tclFp

  ::fwk::printInfo "done with $moduleSimTclFile"
}
# ==============================================================================
#! export HW and bit file to out folder
proc exportOut {} {

  set top [get_property TOP [current_fileset]]
  set dir [get_property DIRECTORY [get_runs -filter {CURRENT_STEP==write_bitstream}]]

  # we assume that bit file is always after finished build, if not somethings went wrong
  file copy -force ${dir}/${top}.bit $::fwk::ProjectPath/out/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}_${::fwk::VerString}.bit
  file copy -force ${dir}/${top}.bin $::fwk::ProjectPath/out/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}_${::fwk::VerString}.bin

  # Also export .ltx file (probe file) if exists
  if { [file exists ${dir}/${top}.ltx ]} {
    ::fwk::catchHdl "file copy -force ${dir}/${top}.ltx $::fwk::ProjectPath/out/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}_${::fwk::VerString}.ltx"
  }

  # Also export .mmi file (meminfo, from write_mem_info) if exists
  if { [file exists ${dir}/${top}.mmi ]} {
    ::fwk::catchHdl "file copy -force ${dir}/${top}.mmi $::fwk::ProjectPath/out/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}_${::fwk::VerString}.mmi"
  }

  if {[lsearch [info commands] write_hw_platform] < 0} {
    ::fwk::printWarning "Will not export .xsa file: Only supported by Vivado 2019.2 or later"

    ::fwk::printInfo "Exporting .hdf for SDK to $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.sdk"
    file mkdir $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.sdk
    file copy -force $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.runs/impl_1/$top.sysdef $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.sdk/$top.hdf
  } else {
    write_hw_platform -fixed -force -include_bit -file ${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.xsa/${top}.xsa

    file copy -force ${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.xsa/${top}.xsa $::fwk::ProjectPath/out/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}_${::fwk::VerString}.xsa
    ::fwk::printInfo "Exporting .hdf for SDK to $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.sdk"
    file mkdir $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.sdk
    file copy -force $::fwk::ProjectPath/out/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}_${::fwk::VerString}.xsa $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.sdk/$top.hdf
  }
}

proc updateMem {cpuName elfFile} {

  ::fwk::openProject

  set top [get_property TOP [current_fileset]]
  set dir [get_property DIRECTORY [get_runs -filter {CURRENT_STEP==write_bitstream}]]

  set bitFile [file join ${dir} ${top}.bit]
  set binFile [file join ${dir} ${top}.bin]
  set mmiFile [file join ${dir} ${top}.mmi]

  if {[file exists $elfFile]} {
    cd ${::fwk::PrjBuildPath}
    set cmd [list exec updatemem -force \
               -meminfo ${mmiFile} \
               -data ${elfFile} \
               -bit ${bitFile} \
               -proc ${cpuName} \
               -out ${bitFile}]
    ::fwk::printInfo $cmd

    set result [::fwk::catchHdl $cmd]
    # handle errors
    if {[regexp {ERROR:} $result]} {
      ::fwk::utils::cprint $result {"ERROR" -fg red -style bright}
      ::fwk::exit -1
    }
    puts $result
    ::fwk::printInfo "updatememem done"

    # regenratee BIN file
    write_cfgmem -format bin -loadbit "up 0x0 $bitFile" -force $binFile

  } else {
    ::fwk::printWarning "Elf file does not exist $elfFile"
  }

  ::fwk::printInfo "Export out after update mem"

  exportOut
}

#! open SDK
proc openSdk {} {
  update_compile_order -fileset [current_fileset]
  set top [get_property TOP [current_fileset]]
  launch_sdk -workspace $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.sdk -hwspec $::fwk::PrjPath/${::fwk::PrjBuildName}/${::fwk::PrjBuildName}.sdk/$top.hdf
}

# ==============================================================================
#! export HW and bit file to out folder
proc simProject {} {

  Create Project from  "Running the simulation: $::fwk::src::SimTop with Simulation Time: $::fwk::src::SimTime"
  update_compile_order -fileset sim_1
  set_property top $::fwk::src::SimTop [get_filesets sim_1]
  set_property -name {xsim.simulate.runtime} -value $::fwk::src::SimTime -objects [get_filesets sim_1]
  launch_simulation

  create_wave_config
  save_wave_config $::fwk::PrjBuildPath/${::fwk::PrjBuildName}.wcfg
  add_files -fileset sim_1 -norecurse $::fwk::PrjBuildPath/${::fwk::PrjBuildName}.wcfg
  set_property xsim.view $::fwk::PrjBuildPath/${::fwk::PrjBuildName}.wcfg [get_filesets sim_1]

}

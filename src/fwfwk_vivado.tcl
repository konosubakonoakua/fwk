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
# contains procedures for Xilinx Vivado creation and buidl
# --------------------------------------------------------------------------- #

# ==============================================================================
proc testProject {} {
}

# ==============================================================================
proc cleanProject {} {
  # delete existing project files if existing
  set ProjExt [ list xpr data gen]
  foreach ext $ProjExt {
    set curFile "${::fwfwk::PrjBuildName}.$ext"
    if { [ file exists $curFile ] } {
      file delete -force $curFile
    }
  }

}

# ==============================================================================
proc createProject {} {
  create_project -force $::fwfwk::PrjBuildName
  # Enable -assert flag for the default synth run. Can be disabled in
  # project.tcl in case of issues.
  set_property steps.synth_design.args.assert true [get_runs synth_1]
}

proc openProject {} {
  
  set Prj ${::fwfwk::PrjBuildName}.xpr
  if { ! [ file exists $Prj ] } {
    ## project file isn't there, rebuild it.
    puts "# ERROR: ! Project ${::fwfwk::PrjBuildName} not found. Use create command to recreate it."
    exit -1
  }
  open_project $::fwfwk::PrjBuildName
  update_compile_order -fileset [current_fileset]
  
}
# ==============================================================================
proc closeProject {} {
  close_project
}

# ==============================================================================
proc saveProject {} {}

# ==============================================================================
proc addSources {args srcList} {

  # default library work
  set library ""

  # parse the library argument
  set args [::fwfwk::utils::parseArgValue $args "-lib" library]

  # get file list
  set srcFiles {}
  foreach srcFile $srcList  {
    lappend srcFiles [lindex $srcFile 0]
  }

  # add files
  if { $args == "" } {
    if {[set result [catch {eval add_files $srcFiles} resulttext]]} {
      puts $::errorInfo
      puts "add_files $args $srcFiles"
      exit -2
    }
  } else {
    if {[set result [catch {eval add_files $args $srcFiles} resulttext]]} {
      puts $::errorInfo
      puts "add_files $args $srcFiles"
      exit -2
    }
  }

  # set files properties
  foreach srcItem $srcList  {
    set srcFile   [lindex $srcItem 0]
    set srcType   [lindex $srcItem 1]
    set srcLib    [lindex $srcItem 2]
    set usedIn    [lindex $srcItem 3]
    set procOrder [lindex $srcItem 4]
    switch [string tolower $srcType] { # support upper and lower case in the list or different format
      "vhdl" {
        set_property FILE_TYPE "VHDL" [get_files $srcFile]
        if { $srcLib != "" } { set_property LIBRARY $srcLib [get_files $srcFile] }
        ### ========= PREVIOUS IMPLEMENTATION =========
        # if { $usedIn != "" } { set_property USED_IN $usedIn [get_files $srcFile] }
        ### ========= REWORKED IMPLEMENTATION =========
        if { $usedIn != "" } {
          if {[string compare -nocase $usedIn "simulation"] == 0} {
            # remove the sim file from 'sources_1' to place it in proper simulation fileset
            remove_files $srcFile
            # add file to sim fileset (if $srcLib is set, create corresponding fileset; otherwise use the default sim_1)
            if { $srcLib != "" }    {
              create_fileset -simset -quiet $srcLib
              add_files -fileset $srcLib -norecurse $srcFile
            } else {
              add_files -fileset sim_1 -norecurse $srcFile
            }
          }
          set_property USED_IN $usedIn [get_files $srcFile]
        }
      }
      "vhdl 2008" {
        set_property FILE_TYPE "VHDL 2008" [get_files $srcFile]
        if { $srcLib != "" } { set_property LIBRARY $srcLib [get_files $srcFile] }
        ### ========= PREVIOUS IMPLEMENTATION =========
        # if { $usedIn != "" } { set_property USED_IN $usedIn [get_files $srcFile] }
        ### ========= REWORKED IMPLEMENTATION =========
        if { $usedIn != "" } {
          if {[string compare -nocase $usedIn "simulation"] == 0} {
            # remove the sim file from 'sources_1' to place it in proper simulation fileset
            remove_files $srcFile
            # add file to sim fileset (if $srcLib is set, create corresponding fileset; otherwise use the default sim_1)
            if { $srcLib != "" }    {
              create_fileset -simset -quiet $srcLib
              add_files -fileset $srcLib -norecurse $srcFile
            } else {
              add_files -fileset sim_1 -norecurse $srcFile
            }
          }
          set_property USED_IN $usedIn [get_files $srcFile]
        }
      }
      "verilog" {
        set_property FILE_TYPE "Verilog" [get_files $srcFile]
        if { $srcLib != "" } { set_property LIBRARY $srcLib [get_files $srcFile] }
        ### ========= PREVIOUS IMPLEMENTATION =========
        # if { $usedIn != "" } { set_property USED_IN $usedIn [get_files $srcFile] }
        ### ========= REWORKED IMPLEMENTATION =========
        if { $usedIn != "" } {
          if {[string compare -nocase $usedIn "simulation"] == 0} {
            # remove the sim file from 'sources_1' to place it in proper simulation fileset
            remove_files $srcFile
            # add file to sim fileset (if $srcLib is set, create corresponding fileset; otherwise use the default sim_1)
            if { $srcLib != "" }    {
              create_fileset -simset -quiet $srcLib
              add_files -fileset $srcLib -norecurse $srcFile
            } else {
              add_files -fileset sim_1 -norecurse $srcFile
            }
          }
          set_property USED_IN $usedIn [get_files $srcFile]
        }
      }
      "xdc" {
        ### ========= PREVIOUS IMPLEMENTATION =========
        # #remove_files $srcFile;  # remove xdc file first from global to place in proper constrain set
        # # set_property FILE_TYPE "XDC" [get_files $srcFile]
        # if { $srcLib != "" }    {
        #   create_fileset -constrset -quiet $srcLib
        #   # add_files -fileset $srcLib -norecurse [get_files $srcFile]
        #   add_files -fileset $srcLib $srcFile
        # } else {
        #   # add_files -fileset constrs_1 -norecurse [get_files $srcFile]
        #   add_files -fileset "constrs_1" -norecurse $srcFile
        # } ; # add file to constrains fileset if provided or use default name constrs_1
        # if { $usedIn != "" }    { set_property USED_IN          $usedIn    [get_files $srcFile] }
        # if { $procOrder != "" } { set_property PROCESSING_ORDER $procOrder [get_files $srcFile] }
        # 
        ### ========= REWORKED IMPLEMENTATION =========
        # first remove the xdc file from 'sources_1' to place it in proper constraints fileset
        remove_files $srcFile;
        # add file to constraints fileset (if $srcLib is set, create corresponding fileset; otherwise use the default constrs_1)
        if { $srcLib != "" }    {
          create_fileset -constrset -quiet $srcLib
          add_files -fileset $srcLib -norecurse $srcFile
        } else {
          add_files -fileset constrs_1 -norecurse $srcFile
        }
        set_property FILE_TYPE "XDC" [get_files $srcFile]
        if { $usedIn    != "" } { set_property USED_IN          $usedIn    [get_files $srcFile] }
        if { $procOrder != "" } { set_property PROCESSING_ORDER $procOrder [get_files $srcFile] }
      }
      "tcl" {
        # first remove the Tcl script from 'sources_1' to place it in proper utils fileset
        remove_files $srcFile
        # add script to utils_1 fileset and set file properties
        add_files -fileset utils_1 -norecurse $srcFile
        set_property FILE_TYPE "TCL" [get_files $srcFile]
        if { $srcLib != "" } { set_property LIBRARY $srcLib [get_files $srcFile] }
        # if it's a 'pre/post step' hook script, then set the corresponding run property
        switch $usedIn {
          "pre.synth"                 { set_property STEPS.SYNTH_DESIGN.TCL.PRE                 [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -synthesis]];      set_property USED_IN "synthesis"      [get_files $srcFile]  }
          "post.synth"                { set_property STEPS.SYNTH_DESIGN.TCL.POST                [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -synthesis]];      set_property USED_IN "synthesis"      [get_files $srcFile]  }
          "pre.opt"                   { set_property STEPS.OPT_DESIGN.TCL.PRE                   [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "post.opt"                  { set_property STEPS.OPT_DESIGN.TCL.POST                  [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "pre.power_opt"             { set_property STEPS.POWER_OPT_DESIGN.TCL.PRE             [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "post.power_opt"            { set_property STEPS.POWER_OPT_DESIGN.TCL.POST            [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "pre.place"                 { set_property STEPS.PLACE_DESIGN.TCL.PRE                 [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "post.place"                { set_property STEPS.PLACE_DESIGN.TCL.POST                [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "pre.post_place_power_opt"  { set_property STEPS.POST_PLACE_POWER_OPT_DESIGN.TCL.PRE  [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "post.post_place_power_opt" { set_property STEPS.POST_PLACE_POWER_OPT_DESIGN.TCL.POST [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "pre.phys_opt"              { set_property STEPS.PHYS_OPT_DESIGN.TCL.PRE              [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "post.phys_opt"             { set_property STEPS.PHYS_OPT_DESIGN.TCL.POST             [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "pre.route"                 { set_property STEPS.ROUTE_DESIGN.TCL.PRE                 [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "post.route"                { set_property STEPS.ROUTE_DESIGN.TCL.POST                [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "implementation" [get_files $srcFile]  }
          "pre.write_bitstream"       { set_property STEPS.WRITE_BITSTREAM.TCL.PRE              [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "write_bitstream" [get_files $srcFile] }
          "post.write_bitstream"      { set_property STEPS.WRITE_BITSTREAM.TCL.POST             [get_files $srcFile -of [get_fileset utils_1]] [get_runs [current_run -implementation]]; set_property USED_IN "write_bitstream" [get_files $srcFile] }
          default                     { ::fwfwk::printWarning "Found unknown 'Tcl hook' type '$usedIn' for script $srcFile. Will keep the file in utils_1 fileset, but will not set any 'pre/post step' property." }
        }
      }
      default {
        #do nothing
      }
    }
  }

  # overwrite src lib definition with argument one
  if { "" != $library} {
    set_property library $library [get_files  $srcFiles]
  }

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
  }
  if { [info exists ::env(FWK_VIVADO_HOST)] } {
    set VivadoHost "-host \{$::env(FWK_VIVADO_HOST) $VivadoJobs\}"
  } else {
    set VivadoHost "-jobs $VivadoJobs"
  }

  if {[catch { eval launch_runs synth_1 $VivadoHost } resulttext ]} { puts $resulttext; printRunResults ; exit -1 }
  if {[catch { wait_on_run synth_1 } resulttext ]} { exit -1 }

  if {[catch { eval launch_runs impl_1 $VivadoHost } resulttext ]} { puts $resulttext; printRunResults ;  exit -1 }
  if {[catch { wait_on_run impl_1 } resulttext ]} { exit -1 }

  if {[catch { eval launch_runs impl_1 -to_step write_bitstream $VivadoHost } resulttext ]} { puts $resulttext; printRunResults ;  exit -1 }
  wait_on_run [current_run]

  printRunResults
}

proc printRunResults {} {
  set runMessage {}
  ::fwfwk::printInfo "runs results:"
  puts "--------------------------------"
  set runMessage {}
  # report error of run
  foreach run [get_runs] {
    set result [get_property STATUS $run]
    lappend runMessage [format "RUN: %-*s  %-*s" 27 $result 40 $run]
    set match [regexp {ERROR} $result totalmatch]
    if {1 == $match} {
      puts [::fwfwk::utils::cgrep $runMessage "ERROR" -fg red -style bright]
      set grepResult [::fwfwk::utils::grepFiles "ERROR" [glob ${::fwfwk::PrjBuildPath}/${::fwfwk::PrjBuildName}.runs/${run}/*.log]]
      puts [::fwfwk::utils::cgrep $grepResult "ERROR" -fg red -style bright]
      exit -2
    }
  }
  foreach mes $runMessage { puts $mes }

}



# ==============================================================================
#! add and generate tool IPs using definition list
proc addGenIPs { args ipsList } {

  foreach item $ipsList {
    set ipCoreFile  [lindex $item 0]
    set ipFileType  [lindex $item 1]
    set useIpCon    [lindex $item 2]
    ### set genSimFiles [lindex $item 3]
    set targetType  [lindex $item 3]

    if { "xci" == [string tolower $ipFileType] } {
      ::fwfwk::printInfo "Adding XCI IP core from the list: $ipCoreFile"

      set ipRepoDir   [file dirname $ipCoreFile]
      set ipRepoName  [file rootname [file tail $ipCoreFile]]

      set_property IP_REPO_PATHS $ipRepoDir [current_project]
      update_ip_catalog

      import_ip -files $ipCoreFile

      if {[string compare -nocase $useIpCon "true"] == 0} {
        ::fwfwk::printInfo "Will use the XDC(s) of the IP '$ipRepoName'"
      } else {
        set ipXdcFiles [get_files -of_objects [get_files "${ipRepoName}.xci"] -filter {FILE_TYPE == XDC}]
        set_property IS_ENABLED FALSE [get_files $ipXdcFiles]
        ::fwfwk::printInfo "Disabled the XDC(s) of the IP '$ipRepoName'"
      }

      # ### ========= PREVIOUS IMPLEMENTATION =========
      # if {[string compare -nocase $genSimFiles "true"] == 0} {
      #   ::fwfwk::printInfo "Will generate simulation files for the IP $ipRepoName."
      #   generate_target simulation [get_ips $ipRepoName]
      # } else {
      #   ::fwfwk::printInfo "No simulation file will be generated for the IP $ipRepoName."
      # }

      ### ========= NEW IMPLEMENTATION =========
      generate_target $targetType [get_ips $ipRepoName]
      export_ip_user_files -of_objects [get_ips $ipRepoName] -no_script -sync -force -quiet

      # # Enable this to print out the list of simulation files for the given IP
      # if { ( [string compare -nocase $targetType "all"]        == 0 ) || 
      #      ( [string compare -nocase $targetType "simulation"] == 0 ) } {
      #   set simFiles [get_files -compile_order sources -used_in simulation -of_objects [get_ips $ipRepoName]]
      #   foreach item $simFiles {
      #     if {[string first $ipRepoName [file tail $item]] == 0} {
      #        ::fwfwk::printInfo "IP Sim File : $item"
      #     }
      #   }
      # }

    }
  }

}


# ==============================================================================
#! export HW and bit file to out folder
proc exportOut {} {

  set top [get_property TOP [current_fileset]]
  set dir [get_property DIRECTORY [get_runs -filter {CURRENT_STEP==write_bitstream}]]

  file copy -force ${dir}/${top}.bit $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.bit

  write_hw_platform -fixed -force  -include_bit -file $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.xsa
}

# ==============================================================================
#! export HW and bit file to out folder
proc simProject {} {


  update_compile_order -fileset sim_1
  launch_simulation

  create_wave_config
  save_wave_config $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.wcfg
  add_files -fileset sim_1 -norecurse $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.wcfg
  set_property xsim.view $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.wcfg [get_filesets sim_1]

}

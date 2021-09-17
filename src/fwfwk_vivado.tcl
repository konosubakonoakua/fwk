# -------------------------------------------------------------------------------
# --          ____  _____________  __                                          --
# --         / __ \/ ____/ ___/\ \/ /                 _   _   _                --
# --        / / / / __/  \__ \  \  /                 / \ / \ / \               --
# --       / /_/ / /___ ___/ /  / /               = ( M | S | K )=             --
# --      /_____/_____//____/  /_/                   \_/ \_/ \_/               --
# --                                                                           --
# -------------------------------------------------------------------------------
# -- Copyright (c) 2019 DESY
# -------------------------------------------------------------------------------
# -- Date        Version  Author               Description
# -- 2019-12-22  0.1      Lukasz Butkowski	   Created
# -------------------------------------------------------------------------------
#
# fwfwk_vivado.tcl script for firmware Framework,
# contains procedures for Xilinx Vivado creation and build
# -------------------------------------------------------------------------------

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

  if { $args == "" } {
    if {[set result [catch {eval add_files $srcList} resulttext]]} {
      puts $::errorInfo
      puts "add_files $args $srcList"
      exit -2
    }
  } else {
    if {[set result [catch {eval add_files $args $srcList} resulttext]]} {
      puts $::errorInfo
      puts "add_files $args $srcList"
      exit -2
    }
  }

  if { "" != $library} {
    set_property library $library [get_files  $srcList]
  }
}

# ==============================================================================
proc buildProject {args} {
  # ------------------------------------------------------------------
  # compilation
  reset_run "impl_1"
  reset_run "synth_1"

  if {[catch { launch_runs synth_1 } resulttext ]} { exit -1 }
  if {[catch { wait_on_run synth_1 } resulttext ]} { exit -1 }

  if {[catch { launch_runs impl_1 } resulttext ]} { exit -1 }
  if {[catch { wait_on_run impl_1 } resulttext ]} { exit -1 }

  if {[catch { launch_runs impl_1 -to_step write_bitstream }] } { exit -1 }
  wait_on_run [current_run]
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

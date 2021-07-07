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
# fwfwk_planahead.tcl script for firmware Framework,
# contains procedures for Xilinx ISE project creation and build
# -------------------------------------------------------------------------------

# ==============================================================================
proc testProject {} {
}

# ==============================================================================
proc cleanProject {} {
  # delete existing project files if existing
  set ProjExt [ list ppr data gen]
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
}

# ==============================================================================
proc openProject {} {
  open_project ${::fwfwk::PrjBuildName}.ppr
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
    if {[set result [catch {add_files $srcList} resulttext]]} {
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

  launch_runs synth_1
  wait_on_run synth_1

  launch_runs impl_1
  wait_on_run impl_1

  catch { launch_runs impl_1 -to_step Bitgen }
  wait_on_run [current_run]

}


# ==============================================================================
#! export bit file to out folder
proc exportOut {} {

  set top [get_property TOP [current_fileset]]
  set dir [get_property DIRECTORY [current_run]]
  file copy -force ${dir}/${top}.bit $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.bit
}

# ==============================================================================
#! function add .ngc ipcore file,if not exist it is trying to regenerate xco ipcore
proc genAddIP { IpPath } {

}

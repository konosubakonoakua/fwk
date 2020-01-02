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
# main_xise.tcl script for firmware Framework,
# contains procedures for Xilinx ISE project creation and build
# -------------------------------------------------------------------------------

# ==============================================================================
# namespace definition
namespace eval ::fwfwk::vivado {
  # TODO place procedures definitions with description
}

# ==============================================================================
proc ::fwfwk::vivado::main {command} {
  puts "\n--------------------------------------------------------------------------------"
  puts "-- running ::fwfwk::vivado::main                                                --"
  puts "--------------------------------------------------------------------------------"

  switch $command {
    "create" { create }
    "build"  { build }
    "clean"  { clean }
    "test"   { test }
    default  { puts "\n# ERROR: ::fwfwk::vivado::main Unrecognized command: $command"; exit}
  }

}

# ==============================================================================
proc ::fwfwk::vivado::test {} {

}

# ==============================================================================
proc ::fwfwk::vivado::create {} {

  #check if project build folder exists, create prj and project build folder
  if { ! [file exists $::fwfwk::PrjBuildPath] } {
    if { ![file exists $::fwfwk::PrjPath ] } { file mkdir $::fwfwk::PrjPath }
    file mkdir $::fwfwk::PrjBuildPath
  }

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  # delete existing project files if existing
  set ProjExt [ list xpr data]
  foreach ext ProjExt {
    set ProjExt "${::fwfwk::PrjBuildName}.$ext"
    if { [ file exists $ProjExt ] } {
      file delete -force $ProjExt
    }
  }

  # new project
  puts "\n# INFO: Creating ( $::fwfwk::PrjBuildName ) Vivado project ... \n"

  create_project -force $::fwfwk::PrjBuildName

  # Enable -assert flag for the default synth run. Can be disabled in
  # project.tcl in case of issues.
  set_property steps.synth_design.args.assert true [get_runs synth_1]


  # add BSP and App
  ::fwfwk::addBspApp

  # set project properties from BSP, FPGA type, etc..
  ::fwfwk::src::bsp::setPrjProperties

  #set sources
  ::fwfwk::setSources

  # set properties
  ::fwfwk::setProperties

  # exit Vivado tool
  exit

}

# ==============================================================================
proc ::fwfwk::vivado::addSourcess {args srcList} {

  if { $args == "" } {
    if {[set result [catch {add_files $srcList} resulttext]]} {
      puts $::errorInfo
      puts "args: $args"
      puts "src : $src "
      exit -2
    }
  } else {
    if {[set result [catch {add_files $args $srcList} resulttext]]} {
      puts $::errorInfo
      puts "args: $args"
      puts "src : $src "
      exit -2
    }
  }

}


# ==============================================================================
proc ::fwfwk::vivado::build {args} {


  puts "\n# Running build of ($::fwfwk::PrjBuildName) project...\n"

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  # open project
  open_project ${$::fwfwk::PrjBuildName}.ppr

  update_compile_order -fileset [current_fileset]

  # ------------------------------------------------------------------
  # main compilation
  # ------------------------------------------------------------------
  reset_run "impl_1"
  reset_run "synth_1"

  launch_runs synth_1
  wait_on_run synth_1

  launch_runs impl_1
  wait_on_run impl_1

  catch { launch_runs impl_1 -to_step write_bitstream }
  wait_on_run [current_run]

  close_project
  # ------------------------------------------------------------------

  # TODO copy bit file to out folder

  puts "-------------------------------------------------\n"
  puts "\n# INFO: Run completed (successfully).\n"

  exit
}




# ==============================================================================
#! function add .ngc ipcore file,if not exist it is trying to regenerate xco ipcore
proc ::fwfwk::vivado::genAddIP { IpPath } {


}

# ==============================================================================
proc ::fwfwk::vivado::clean {} {

  puts "\n# Running clean of ($::fwfwk::PrjBuildName) project...\n"

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  set fileslist [glob -nocomplain -directory ./ -tails *]
  regsub -all ipcores $fileslist "" fileslist
  regsub -all ${::fwfwk::PrjBuildName}.xpr $fileslist "" fileslist
  foreach file $fileslist {
    puts "deleting $file"
    file delete -force $file
  }
}

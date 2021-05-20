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
namespace eval ::fwfwk::planahead {
  # TODO place procedures definitions with description
  namespace export create addSources build exportOut genAddIP clean
}

# ==============================================================================
proc ::fwfwk::planahead::main {command} {
  puts "\n--------------------------------------------------------------------------------"
  puts "-- running ::fwfwk::planahead::main                                                --"
  puts "--------------------------------------------------------------------------------"

  switch $command {
    "create" { create }
    "build"  { build }
    "clean"  { clean }
    "test"   { test }
    "gui"    {}
    default  { puts "\n# ERROR: ::fwfwk::planahead::main Unrecognized command: $command"; exit}
  }

  return 0
}

# ==============================================================================
proc ::fwfwk::planahead::test {} {
}

# ==============================================================================
proc ::fwfwk::planahead::create {} {

  #check if project build folder exists, create prj and project build folder
  if { ! [file exists $::fwfwk::PrjBuildPath] } {
    if { ![file exists $::fwfwk::PrjPath ] } { file mkdir $::fwfwk::PrjPath }
    file mkdir $::fwfwk::PrjBuildPath
  }

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  # delete existing project files if existing
  set ProjExt [ list ppr data]
  foreach ext $ProjExt {
    set ProjExt "${::fwfwk::PrjBuildName}.$ext"
    if { [ file exists $ProjExt ] } {
      file delete -force $ProjExt
    }
  }

  # new project
  puts "\n# INFO: Creating ( $::fwfwk::PrjBuildName ) planAhead project ... \n"

  create_project -force $::fwfwk::PrjBuildName

   # set project properties from BSP, FPGA type, etc..
  ::fwfwk::setPrjProperties

  #set sources
  ::fwfwk::setSources

  # set properties
  ::fwfwk::setProperties

  # execute doOnCreate
  ::fwfwk::doOnCreate

  #close_project
}

# ==============================================================================
proc ::fwfwk::planahead::addSources {args srcList} {

  # default library work
  set library ""

  set optionIndex [lsearch $args "-lib"]
  if {$optionIndex > -1} {
    set tempName [lindex $args [expr {$optionIndex + 1}]]
    if {0 != [string length $tempName]} {
      set library $tempName
      set args [lreplace $args $optionIndex [expr {$optionIndex + 1}]]
    } else { set args [lreplace $args $optionIndex $optionIndex ]}
  }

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
proc ::fwfwk::planahead::build {args} {


  puts "\n# Running build of ($::fwfwk::PrjBuildName) project...\n"

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  # open project
  set ProjExt "${::fwfwk::PrjBuildName}.ppr"
  open_project $ProjExt

  puts "\n-------------------------------------------------"
  # execute doOnBuild
  ::fwfwk::doOnBuild
  puts "-------------------------------------------------"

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

  catch { launch_runs impl_1 -to_step Bitgen }
  wait_on_run [current_run]

  ::fwfwk::planahead::exportOut

  close_project
  puts "-------------------------------------------------\n"
  puts "\n# INFO: Run completed (successfully).\n"

}


# ==============================================================================
#! export bit file to out folder
proc ::fwfwk::planahead::exportOut {} {

  set top [get_property TOP [current_fileset]]
  set dir [get_property DIRECTORY [current_run]]

  # copy bit file to out folder
  if {![file exists $::fwfwk::ProjectPath/out]} { file mkdir $::fwfwk::ProjectPath/out }
  if {![file exists $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}]} { file mkdir $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName} }

  file copy -force ${dir}/${top}.bit $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.bit

}


# ==============================================================================
#! function add .ngc ipcore file,if not exist it is trying to regenerate xco ipcore
proc ::fwfwk::planahead::genAddIP { IpPath } {


}


# ==============================================================================
proc ::fwfwk::planahead::clean {} {

  puts "\n# INFO: Cleaning the project folder of ($::fwfwk::PrjBuildName)...\n"

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  set fileslist [glob -nocomplain -directory ./ -tails *]
  regsub -all ipcores $fileslist "" fileslist
  regsub -all ${::fwfwk::PrjBuildName}.ppr $fileslist "" fileslist
  foreach file $fileslist {
    puts "Deleting $file"
    file delete -force $file
  }

  if {[file exists $::fwfwk::ProjectPath/out]} {

    cd $::fwfwk::ProjectPath/out

    set fileslist [glob -nocomplain -directory . -tails *]

    foreach file $fileslist {
      puts "Deleting $file"
      file delete -force $file
    }
  }

}

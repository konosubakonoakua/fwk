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
  namespace export create addSources build exportOut genAddIP clean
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
    "gui"    {}
    default  { puts "\n# ERROR: ::fwfwk::vivado::main Unrecognized command: $command"}
  }

  return 0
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

  # set project properties from BSP, FPGA type, etc..
  ::fwfwk::setPrjProperties

  #set sources
  ::fwfwk::setSources

  # set properties
  ::fwfwk::setProperties

  # execute doOnCreate
  ::fwfwk::doOnCreate

}

# ==============================================================================
proc ::fwfwk::vivado::addSources {args srcList} {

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
proc ::fwfwk::vivado::build {args} {


  puts "\n# Running build of ($::fwfwk::PrjBuildName) project...\n"

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  # open project
  open_project $::fwfwk::PrjBuildName

  update_compile_order -fileset [current_fileset]

  puts "\n-------------------------------------------------"
  # execute doOnBuild
  ::fwfwk::doOnBuild
  puts "-------------------------------------------------"

  # ------------------------------------------------------------------
  # main compilation
  # ------------------------------------------------------------------
  reset_run "impl_1"
  reset_run "synth_1"

  if {[catch { launch_runs synth_1 } resulttext ]} { exit -1 }
  if {[catch { wait_on_run synth_1 } resulttext ]} { exit -1 }

  if {[catch { launch_runs impl_1 } resulttext ]} { exit -1 }
  if {[catch { wait_on_run impl_1 } resulttext ]} { exit -1 }

  if {[catch { launch_runs impl_1 -to_step write_bitstream }] } { exit -1 }
  wait_on_run [current_run]

  ::fwfwk::vivado::exportOut

  close_project
  # ------------------------------------------------------------------
  puts "-------------------------------------------------\n"
  puts "\n# INFO: Run completed (successfully).\n"

}

# ==============================================================================
#! export HW and bit file to out folder
proc ::fwfwk::vivado::exportOut {} {

  set top [get_property TOP [current_fileset]]
  set dir [get_property DIRECTORY [get_runs -filter {CURRENT_STEP==write_bitstream}]]

  # copy bit file to out folder
  if {![file exists $::fwfwk::ProjectPath/out]} { file mkdir $::fwfwk::ProjectPath/out }
  if {![file exists $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}]} { file mkdir $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName} }

  file copy -force ${dir}/${top}.bit $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.bit

  write_hw_platform -fixed -force  -include_bit -file $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.xsa

}

# ==============================================================================
proc ::fwfwk::vivado::clean {} {

  puts "\n# INFO: Cleaning the project folder of ($::fwfwk::PrjBuildName)...\n"

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  set fileslist [glob -nocomplain -directory ./ -tails *]
  regsub -all ipcores $fileslist "" fileslist
  regsub -all ${::fwfwk::PrjBuildName}.xpr $fileslist "" fileslist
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

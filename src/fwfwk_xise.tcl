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
namespace eval ::fwfwk::xise {
  # TODO place procedures definitions with description
  namespace export create addSources build exportOut genAddIP clean
}

# ==============================================================================
proc ::fwfwk::xise::main {command} {
  puts "\n--------------------------------------------------------------------------------"
  puts "-- running ::fwfwk::xise::main                                                --"
  puts "--------------------------------------------------------------------------------"

  switch $command {
    "create" { create }
    "build"  { build }
    "clean"  { clean }
    "test"   { test }
    "gui"   { }
    default  { puts "\n# ERROR: ::fwfwk::xise::main Unrecognized command: $command"; exit}
  }

}

# ==============================================================================
proc ::fwfwk::xise::test {} {

}

# ==============================================================================
proc ::fwfwk::xise::create {} {

  #check if project build folder exists, create prj and project build folder
  if { ! [file exists $::fwfwk::PrjBuildPath] } {
    if { ![file exists $::fwfwk::PrjPath ] } { file mkdir $::fwfwk::PrjPath }
    file mkdir $::fwfwk::PrjBuildPath
  }

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  # delete existing project files if existing
  set ProjExt [ list ise xise gise ]
  foreach ext $ProjExt {
    set ProjName "${::fwfwk::PrjBuildName}.$ext"
    if { [ file exists $ProjName ] } {
      file delete $ProjName
    }
  }

  # new project
  puts "\n# INFO: Creating ( $::fwfwk::PrjBuildName ) xise project ... \n"

  project new $::fwfwk::PrjBuildName

  # open project
  if { ! [ ::fwfwk::xise::openProject ] } { return false }

  # set project properties, FPGA type, etc..
  ::fwfwk::setPrjProperties

  #set sources
  ::fwfwk::setSources

  # set properties
  ::fwfwk::setProperties

  # execute doOnCreate
  ::fwfwk::doOnCreate

  # saving ISE project
  project save
  # closing ISE project
  project close

}

# ==============================================================================
proc ::fwfwk::xise::addSources {args srcList} {

  # default library work
  set library ""

  set optionIndex [lsearch $args "-lib"]
  if {$optionIndex > -1} {
    set tempName [lindex $args [expr {$optionIndex + 1}]]
    if {0 != [string length $tempName]} {
      set library $tempName
      if {[catch { lib_vhdl get $library name } resulttext ]} {
        puts "#INFO: Creating library: $library"
        lib_vhdl new $library
      }

      set args [lreplace $args $optionIndex [expr {$optionIndex + 1}]]
    } else { set args [lreplace $args $optionIndex $optionIndex ]}
  }

  if { "" != $library } {
    lappend args -lib_vhdl
    lappend args $library
  }

  foreach src $srcList {
    if { $args == "" } {

      if {[set result [catch {eval xfile add $src} resulttext]]} {
        puts $::errorInfo
        puts "args: $args"
        puts "src : $src "
        exit -2
      }
    } else {

      if {[set result [catch {eval xfile add $src $args} resulttext]]} {
        puts $::errorInfo
        puts "args: $args"
        puts "src : $src "
        exit -2
      }
    }
  }
}


# ==============================================================================
proc ::fwfwk::xise::build {args} {


  puts "\n# Running build of ($::fwfwk::PrjBuildName) project...\n"

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  # open project
  if { ! [ ::fwfwk::xise::openProject ] } { return false }

  puts "\n-------------------------------------------------"
  # execute doOnBuild
  ::fwfwk::doOnBuild
  puts "-------------------------------------------------"
  # ------------------------------------------------------------------
  # TODO create info files with version only if synthesize not done
  # set task "Synthesize"

  # set status [ process get $task status ]
  # if { ( ( $status != "up_to_date" ) && ( $status != "warnings" ) ) } {
  #  create_info_files
  # }

  # ------------------------------------------------------------------
  # main compilation
  # ------------------------------------------------------------------
  set task "Generate Programming File"
  puts "# Running '$task'"

  set result [ process run "$task" ]
  # check process status (and result)
  set tskstatus [ process get $task status ]
  puts "Task '$task' Status: $tskstatus , result: $result"
  # if { ( ( $status != "up_to_date" ) && } -- problem with multiple project on the same source
  if { $tskstatus == "errors" || \
      $tskstatus == "never_run" || \
      ! $result  } {
    puts "# ERROR: $::fwfwk::PrjBuildName $task run failed, check run output for details.\n"
    return false
  }
  # ERROR check. check if other process were successful in case generate is out of date ?
  if { $tskstatus == "out_of_date" } {
    set tskstatus [ process get "Synthesize" status ]
    if { $tskstatus == "errors" } {
      puts "# ERROR:! $::fwfwk::PrjBuildName $task run failed because of XST process, check output for details. !\n"
      return false }
    set tskstatus [ process get "Translate" status ]
    if { $tskstatus == "errors" } {
      puts "# ERROR:! $::fwfwk::PrjBuildName $task run failed because of Translate process, check output for details. !\n"
      return false }
    set tskstatus [ process get "Map" status ]
    if { $tskstatus == "errors" } {
      puts "# ERROR:! $::fwfwk::PrjBuildName $task run failed because of Map process, check output for details. !\n"
      return false }
    set tskstatus [ process get "Place & Route" status ]
    if { $tskstatus == "errors" } {
      puts "# ERROR:! $::fwfwk::PrjBuildName $task run failed because of Place & Route process, check output for details. !\n"
      return false }
  }
  # ------------------------------------------------------------------
  set top [ project get top ]

  # copy bit file to out folder
  if {![file exists $::fwfwk::ProjectPath/out]} { file mkdir $::fwfwk::ProjectPath/out }
  if {![file exists $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}]} { file mkdir $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName} }

  file copy -force $::fwfwk::PrjBuildPath/${top}.bit $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.bit
  puts "\n-------------------------------------------------\n"
  puts "BIT file: $top.bit moved to $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.bit\n"

  puts "-------------------------------------------------\n"
  puts "\n# INFO: Run completed (successfully).\n"

  project close

  return true
}


# ==============================================================================
proc ::fwfwk::xise::openProject {} {

  set Prj ${::fwfwk::PrjBuildName}.xise
  if { ! [ file exists $Prj ] } {

    ## project file isn't there, rebuild it.
    puts "# ERROR: ! Project ${::fwfwk::PrjBuildName} not found. Use ::fwfwk::xise::create to recreate it."
    return false
  }

  project open $Prj

  return true

}


# ==============================================================================
#! function add .ngc ipcore file,if not exist it is trying to regenerate xco ipcore
proc ::fwfwk::xise::genAddIP { IpPath } {

  set IpPath [file normalize $IpPath]
  set ipCoreName [file rootname [file tail $IpPath]]
  set ipCoreFile [file tail $IpPath]
  set ipCorePath $::fwfwk::PrjBuildPath/ipcores

  if {[file exists "$ipCorePath/${ipCoreName}/${ipCoreName}.ngc"] } {
    puts "# INFO: adding IP core ${ipCoreName} generated netlist\n $ipCorePath/${ipCoreName}/${ipCoreName}.ngc"
    xfile add "${ipCorePath}/${ipCoreName}/${ipCoreName}.ngc"

  } else {
    puts "\n ! Regenerating core: $ipCoreName !\n"
    set CurrDir [pwd]
    #create IP folder if does not exist
    if {![file exists $ipCorePath ]} {file mkdir $ipCorePath}
    if {![file exists ${ipCorePath}/${ipCoreName} ]} { file mkdir ${ipCorePath}/${ipCoreName}}
    cd ${ipCorePath}/${ipCoreName}
    file copy -force $IpPath ${ipCorePath}/${ipCoreName}/${ipCoreFile}

    set device [ project get device ]
    set speed [ project get speed ]
    set package [ project get package ]
    set lang [ project get "Preferred Language" ]
    source [ ::fwfwk::xise::findRtfPath "data/projnav/scripts/dpm_cgUtils.tcl" ]
    set result [ run_cg_regen ${ipCoreName} "${device}${speed}${package}" $lang CURRENT ]
    cd $CurrDir

    xfile add "${ipCorePath}/${ipCoreName}/${ipCoreName}.ngc"
    puts "\n# INFO: regeneration of $ipCoreName  is done !\n"

  }
}

# ==============================================================================
#! returns path for xilinx tools based on envarionment variable
proc ::fwfwk::xise::findRtfPath { relativePath } {
   set xilenv ""
   if { [info exists ::env(XILINX) ] } {
      if { [info exists ::env(MYXILINX)] } {
         set xilenv [join [list $::env(MYXILINX) $::env(XILINX)] $::xilinx::path_sep ]
      } else {
         set xilenv $::env(XILINX)
      }
   }
   foreach path [ split $xilenv $::xilinx::path_sep ] {
      set fullPath [ file join $path $relativePath ]
      if { [ file exists $fullPath ] } {
         return $fullPath
      }
   }
   return ""
}

# ==============================================================================
proc ::fwfwk::xise::genReport {} {

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  if { ! [ ::fwfwk::xise::openProject ] } { return false }
  set top [ project get top ]
  regsub -all {/} $top "" top
  project close
  set rc [catch {exec xreport $top &} msg]

  return rc
}

# ==============================================================================
proc ::fwfwk::xise::clean {} {

  puts "\n# Running clean of ($::fwfwk::PrjBuildName) project...\n"

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  set fileslist [glob -nocomplain -directory ./ -tails *]
  regsub -all ipcores $fileslist "" fileslist
  regsub -all ${::fwfwk::PrjBuildName}.xise $fileslist "" fileslist
  regsub -all ${::fwfwk::PrjBuildName}.gise $fileslist "" fileslist
  foreach file $fileslist {
    puts "deleting $file"
    file delete -force $file
  }
}


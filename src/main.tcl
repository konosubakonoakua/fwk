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
# main tcl script for firmware Framework
# -------------------------------------------------------------------------------

namespace eval ::fwfwk {}

global Exit

# -----------------------------------------------------------------------------
# main
proc ::fwfwk::main {args} {

  global scriptFolder
  global excutionFolder

  # set lang to be used
  set ::env(LANG) "en_US.UTF-8"
  set ::env(LANGUAGE) "en_US.UTF-8"
  set ::env(LC_ALL) "en_US.UTF-8"

  set dispScriptFile [file normalize [info script]]
  set scriptFolder [file dirname $dispScriptFile]
  set excutionFolder [pwd]

  # if rexecuting, Path already exist:
  if {[info exists ::fwfwk::ProjectPath] } {
    cd $::fwfwk::ProjectPath/fwk/src
  } else {
    # go to script location
    cd $scriptFolder

    # set absolute path of the current project
    set ::fwfwk::ProjectPath [file normalize "../../"]
    set ::fwfwk::Path ${::fwfwk::ProjectPath}/fwk/src
  }

  # source main framework
  source fwfwk.tcl

  # default variables settings
  set taskoption ""
  set addressType ""
  set toolType ""
  set Exit 0
  set configFile "../../cfg/default.cfg"

  puts "\n--------------------------------------------------------------------------------"
  puts "-- running firmware framework main tcl script                 & MSK DESY &    --"
  puts "--------------------------------------------------------------------------------"
  puts "\n# INFO: Absolute path of the firmware framework project:\n# INFO: \[::fwfwk::ProjectPath\] ${::fwfwk::ProjectPath}\n"

  #puts "Arguments:"
  puts "# INFO: main.tcl \[args\]: $args\n"

  if { [llength $args] == 0 } {
    return true
  }

  # get noexit option arg
  set optionIndex [lsearch $args "--exit"]
  if {$optionIndex > -1} {
    set Exit 1
    set args [lreplace $args $optionIndex $optionIndex ]
  }

  # get project config file arg
  set optionIndex [lsearch $args "-c"]
  if {$optionIndex > -1} {
    set tempName [lindex $args [expr {$optionIndex + 1}]]
    if {0 != [string length $tempName]} {
      set configFile $tempName
      set args [lreplace $args $optionIndex [expr {$optionIndex + 1}]]
    } else { set args [lreplace $args $optionIndex $optionIndex ]}
  }
  # get tool
  set optionIndex [lsearch $args "-t"]
  if {$optionIndex > -1} {
    set tempName [lindex $args [expr {$optionIndex + 1}]]
    if {0 != [string length $tempName]} {
      set toolType $tempName
      set args [lreplace $args $optionIndex [expr {$optionIndex + 1}]]
    } else { set args [lreplace $args $optionIndex $optionIndex ]}
  }

  ::fwfwk::loadProjectInfo $configFile

  if { $toolType != $::fwfwk::ToolType && $toolType != "" } {
    puts "\n# WARNING: overwriting default tool type with  $toolType\n"
    set ::fwfwk::ToolType $toolType }

  # --------------------------------------------
  eval ::fwfwk::run $args
  # --------------------------------------------

  cd $excutionFolder

  # exit tool
  if { $Exit == 1 } {
    puts "Exiting tool..."
    exit
  }

}

# -----------------------------------------------------------------------------
proc ::fwfwk::run { args } {

  variable taskOption {}
  variable addressType {}

  # get addrestype option args
  set optionIndex [lsearch $args "-a"]
  if {$optionIndex > -1} {
    set tempName [lindex $args [expr {$optionIndex + 1}]]
    if {0 != [string length $tempName]} {
      set addressType $tempName
      set args [lreplace $args $optionIndex [expr {$optionIndex + 1}]]
    } else { set args [lreplace $args $optionIndex $optionIndex ]}
  }

  # get task option arg
  set optionIndex [lsearch $args "-o"]
  if {$optionIndex > -1} {
    set tempName [lindex $args [expr {$optionIndex + 1}]]
    if {0 != [string length $tempName]} {
      set taskOption $tempName
      set args [lreplace $args $optionIndex [expr {$optionIndex + 1}]]
    } else { set args [lreplace $args $optionIndex $optionIndex ]}
  }

  ::fwfwk::getVersion ::fwfwk
  ::fwfwk::printProjectInfo
  ::fwfwk::listSubmodules

  foreach option $args {
    switch $option {
      "info"   {
        # default prints just initial
      }
      "init" {
        ::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl
      }
      "reinit" {
        namespace delete ::fwfwk::src
        ::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl
      }
      "addr"   {
        # ::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl
        source ${::fwfwk::Path}/fwfwk_addr.tcl; ::fwfwk::addr::main $addressType
      }
      default  {

        #::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl

        puts "# INFO: Sourcing  fwfwk_${::fwfwk::ToolType}.tcl"
        source ${::fwfwk::Path}/fwfwk_${::fwfwk::ToolType}.tcl; ::fwfwk::${::fwfwk::ToolType}::main $option
      }
    }
  }
}

# -----------------------------------------------------------------------------
if {[set result [catch { eval ::fwfwk::main $::argv } resulttext]]} {
  puts "\n !! Project script failed: \n"
  set einfo $::errorInfo
  set ecode $::errorCode
  puts "\[CODE\]: $ecode"
  puts "\[ERROR\]:\n $einfo"
  if { $Exit == 1 } {
    puts "Exiting tool..."
    exit -2
  }
}

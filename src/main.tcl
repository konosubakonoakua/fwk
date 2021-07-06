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
set Exit 0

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
  
  # source fwfwk utils library
  source fwfwk_utils.tcl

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
    return
  }

  # get noexit option arg
  set args [::fwfwk::utils::parseArgFlag $args "--exit" Exit]

  # get project config file arg
  set args [::fwfwk::utils::parseArgValue $args "-c" configFile]
  
  # get tool
  set args [::fwfwk::utils::parseArgValue $args "-t" toolType]

  ::fwfwk::loadProjectInfo $configFile

  if { $toolType != $::fwfwk::ToolType && $toolType != "" } {
    puts "\n# WARNING: overwriting default tool type with  $toolType\n"
    set ::fwfwk::ToolType $toolType }

  # --------------------------------------------
  set runResult [eval ::fwfwk::run $args]
  # --------------------------------------------

  cd $excutionFolder

  # exit tool
  if { $Exit == 1 } {
    puts "Exiting tool..."
    exit $runResult
  }

}

# -----------------------------------------------------------------------------
proc ::fwfwk::run { args } {

  variable taskOption {}
  variable addressType {}

  # get addrestype option args
  set args [::fwfwk::utils::parseArgValue $args "-a" addressType]

  # get task option arg
  set args [::fwfwk::utils::parseArgValue $args "-o" taskOption]

  ::fwfwk::getVersion ::fwfwk
  ::fwfwk::printProjectInfo
  ::fwfwk::listSubmodules

  # source the tool backend 
  puts "# INFO: Sourcing  fwfwk_${::fwfwk::ToolType}.tcl"
  namespace eval ::fwfwk::tool {
    # indicates whether the tool has tool-specific procedures
    variable SetPrjProperties 1

    source ${::fwfwk::Path}/fwfwk_${::fwfwk::ToolType}.tcl
    namespace export createProject buildProject cleanProject
    namespace export genAddIP exportOut addSources
  }

  foreach task $args {
    switch $task {
      "info"   {
        # default prints just initial
      }
      "init" {
        namespace delete ::fwfwk::src
        ::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl
      }
      "reinit" {
        namespace delete ::fwfwk::src
        ::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl
      }
      "addr"   {
        # ::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl
        source ${::fwfwk::Path}/fwfwk_addr.tcl; ::fwfwk::addr::main $addressType "."
      }
      "create" { ::fwfwk::create }
      "build"  { ::fwfwk::build }
      "clean"  { ::fwfwk::clean }
      "test"   { ::fwfwk::test }
      "gui"    { ::fwfwk::gui }
      default  { 
        puts "\n# ERROR: Unrecognized command: $command"
        return -1
      } 
    }
  }
  return 0
}

# -----------------------------------------------------------------------------
if { [catch { eval ::fwfwk::main $::argv } resulttext] } {
  puts "\n !! Project script failed: \n"
  set einfo $::errorInfo
  set ecode $::errorCode
  puts "\[CODE\]: $ecode"
  puts "\[ERROR\]:\n $einfo"
  if { $Exit == 1 } {
    puts "Exiting tool..."
    exit -10
  }
}

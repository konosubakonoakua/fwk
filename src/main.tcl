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

# -----------------------------------------------------------------------------
# main
proc main {} {

  global scriptFolder
  global excutionFolder

  # set lang to be used
  set ::env(LANG) "en_US.UTF-8"
  set ::env(LANGUAGE) "en_US.UTF-8"
  set ::env(LC_ALL) "en_US.UTF-8"

  set dispScriptFile [file normalize [info script]]
  set scriptFolder [file dirname $dispScriptFile]
  set excutionFolder [pwd]

  # go to script location
  cd $scriptFolder

  #  puts [info nameofexecutable]
  # source main framework
  source fwfwk.tcl

  # set absolute path of the current project
  set ::fwfwk::ProjectPath [file normalize "../../"]

  #
  set taskoption ""
  set addressType ""
  set toolType ""
  set configFile "../../cfg/default.cfg"

  puts "\n--------------------------------------------------------------------------------"
  puts "-- running firmware framework main tcl script                 & MSK DESY &    --"
  puts "--------------------------------------------------------------------------------"
  puts "\n# INFO: Absolute path of the firmware framework project:\n# INFO: \[::fwfwk::ProjectPath\] ${::fwfwk::ProjectPath}\n"

  #puts "Arguments:"
  puts "# INFO: main.tcl \[argv\]: $::argv\n"

  if { [llength $::argv] == 0 } {
    return true
  }

  # get addrestype option arg
  set optionIndex [lsearch $::argv "-a"]
  if {$optionIndex > -1} {
    set tempName [lindex $::argv [expr $optionIndex + 1]]
    if {0 != [string length $tempName]} {
      set addressType $tempName
      set ::argv [lreplace $::argv $optionIndex [expr $optionIndex + 1]]
   }
  }
  # get task option arg
  set optionIndex [lsearch $::argv "-o"]
  if {$optionIndex > -1} {
    set tempName [lindex $::argv [expr $optionIndex + 1]]
    if {0 != [string length $tempName]} {
      set taskoption $tempName
      set ::argv [lreplace $::argv $optionIndex [expr $optionIndex + 1]]
   }
  }

  # get project config file arg
  set optionIndex [lsearch $::argv "-c"]
  if {$optionIndex > -1} {
    set tempName [lindex $::argv [expr $optionIndex + 1]]
    if {0 != [string length $tempName]} {
      set configFile $tempName
      set ::argv [lreplace $::argv $optionIndex [expr $optionIndex + 1]]
   }
  }
  # get tool
  set optionIndex [lsearch $::argv "-t"]
  if {$optionIndex > -1} {
    set tempName [lindex $::argv [expr $optionIndex + 1]]
    if {0 != [string length $tempName]} {
      set toolType $tempName
      set ::argv [lreplace $::argv $optionIndex [expr $optionIndex + 1]]
   }
  }

  ::fwfwk::getVersion ::fwfwk

  ::fwfwk::loadProjectInfo $configFile
  ::fwfwk::printProjectInfo

  if { $toolType != $::fwfwk::ToolType && $toolType != "" } {
    puts "\n# WARNING: overwriting default tool type with  $toolType\n"
    set ::fwfwk::ToolType $toolType }

  foreach option $::argv {
    switch $option {
      "info"   {
        # by default show only print info, additionally print init process
        if { $taskoption == "init" } {::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl }
      }
      "addr"   {
        ::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl
        source fwfwk_addr.tcl; ::fwfwk::addr::main $addressType
      }
      default  {
        ::fwfwk::addSrcModule ::fwfwk src $::fwfwk::ProjectTcl

        puts "# INFO: Sourcing  fwfwk_${::fwfwk::ToolType}.tcl"
        source fwfwk_${::fwfwk::ToolType}.tcl; ::fwfwk::${::fwfwk::ToolType}::main $option
        exit
      }
    }
  }
}
# -----------------------------------------------------------------------------
# if {[set result [catch {fwk_main} resulttext]]} {
if {[set result [catch {main} resulttext]]} {
    puts "\n !! Project script failed: \n"
    set einfo $::errorInfo
    set ecode $::errorCode
    puts "\[CODE\]: $ecode"
    puts "\[ERROR\]:\n $einfo"
    exit -2
}
exit

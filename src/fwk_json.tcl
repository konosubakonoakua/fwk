
## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2025 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2025-01-20
# @author Lukasz Butkowski  <lukasz.butkowski@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# generate json files from fwk projects
# --------------------------------------------------------------------------- #

package require json::write

namespace eval ::fwk::json {

  variable keyMap {}

  # -----------------------------------
  # default keys map for dict to json conversion
  dict set keyMap Name      string
  dict set keyMap Type      string
  dict set keyMap UsedIn    string
  dict set keyMap Desc      string
  dict set keyMap Parent    string
  dict set keyMap Libraries string
  dict set keyMap Library   string

  dict set keyMap Config    array
  dict set keyMap ToolArgs  array
  dict set keyMap Generics  array
  dict set keyMap Sources   dictlist
  dict set keyMap Templates dictlist

}

proc ::fwk::json::dict2json { mydict {keyMap {}} {last 0} } {

  set accumulate {}

  dict for {key value} $mydict {
    # special key handling instead of auto detection
    if {[dict exists $keyMap $key]} {
      set type [dict get $keyMap $key]
      switch $type {
        "string" {
          lappend accumulate $key [json::write string $value]
        }
        "number" {
          lappend accumulate $key [expr {$value}]
        }
        "dictlist" {
          lappend accumulate $key [dictlist2json $value $keyMap]
        }
        "list" {
          lappend accumulate $key [json::write array $value]
        }
        "array" {
          lappend accumulate $key [dict2json $value $keyMap 1]
        }
      }

    } else { # auto detection

      if { [llength $value] > 1 } {
        if { $last == 1 } { # do not iterate over dict, tread it as a list
          lappend accumulate $key [list2json $value]
        } else {
          lappend accumulate $key [dict2json $value $keyMap]
        }
      } else {
        if {[string is double -strict $value]} {
          lappend accumulate $key [expr {$value}]
        } else {
          lappend accumulate $key [json::write string $value]
        }
      }
    }
  }
  return [json::write object {*}$accumulate]
}

proc ::fwk::json::dictlist2json { data {keyMap {}}} {
  set jsonArray "\["
  set cnt [llength $data]
  set iter 1
  foreach item $data {
    append jsonArray [dict2json $item $keyMap]
    if { $iter < $cnt} {
      append jsonArray ","
    }
    incr iter
  }
  append jsonArray "\]"
  return $jsonArray
}
proc ::fwk::json::list2json { data } {
  set len [llength $data]
  set cnt 0
  set jsonArray "\["
  foreach item $data {
    if {[string is double -strict $item]} {
      append jsonArray [expr {$item}]
    } else {
      append jsonArray [json::write string $item]
    }
    incr cnt
    if {$cnt ne $len} {
      append jsonArray ","
    }
  }
  append jsonArray "\]"
  return $jsonArray
}

proc ::fwk::json::exportProjectJson {} {

  set JsonDict {}

  dict set JsonDict Project Name $::fwk::ProjectName
  dict set JsonDict Project Conf $::fwk::ProjectConf
  dict set JsonDict Project BuildName $::fwk::PrjBuildName
  dict set JsonDict Project Path $::fwk::ProjectPath
  dict set JsonDict Project Version $::fwk::VerString

  proc jsonModule {Ns} {
    set modDict {}
    foreach child [namespace children $Ns] {
      if {[info exists ${child}::IsSrcModule] == 0} {continue}
      set instName [subst $${child}::InstanceName]
      dict set modDict $instName Name [subst $${child}::Name]
      dict set modDict $instName Version [subst $${child}::VerString]
      dict set modDict $instName Info [array get ${child}::Info]
      dict set modDict $instName Config [array get ${child}::Config]
      dict set modDict $instName Sources [subst $${child}::Sources]
      dict set modDict $instName Templates [subst $${child}::Templates]
      dict set modDict $instName Modules [jsonModule $child]
      dict set modDict $instName AddressSpace [subst $${child}::AddressSpace]
    }
    return $modDict
  }
  if {[namespace exists ::fwk::src ]} {
    dict set JsonDict Sources [concat ${::fwk::src::Sources} ${::fwk::addr::Sources}]
    dict set JsonDict Modules [jsonModule ::fwk::src ]
    dict set JsonDict Ip [jsonModule ::fwk::ip ]

    foreach test ${::fwk::src::Tests} {
      dict set JsonDict Tests [dict get $test Name] $test
    }
    dict set JsonDict AddressSpace $::fwk::src::AddressSpace
  }

  # -----------------------------------
  # convert and save json to file
  variable keyMap
  set jsonFile [open [file join $::fwk::PrjBuildPath $::fwk::PrjBuildName.json] w]
  puts $jsonFile [dict2json $JsonDict $keyMap]
  # puts $jsonFile [::fwk::utils::dict2json $JsonDict]
  # puts $jsonFile [::json::write array $testsJson]
  close $jsonFile
}

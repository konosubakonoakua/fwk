## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2021 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2021-06-07
# @author Andrea Bellandi   <andrea.bellandi@desy.de>
# @author Lukasz Butkowski  <lukasz.butkowski@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# Part of DESY FPGA Firmware Framework (fwk)
# Contains common utilities for internal use
# --------------------------------------------------------------------------- #

namespace eval ::fwk::utils {

  # -----------------------------------------------------------------------------
  ## resolvePath
  # Resolve a path by checking in order:
  #   1. as an absolute (or as-given) path
  #   2. relative to basePath (when provided)
  # Returns the resolved path on success, raises an error otherwise.
  proc resolvePath {path {basePath ""}} {
    if {[file exists $path]} {
      return $path
    }
    if {$basePath ne ""} {
      set relPath [file join $basePath $path]
      if {[file exists $relPath]} {
        return $relPath
      }
    }
    error "Path not found: $path"
  }

  # -----------------------------------------------------------------------------
  ## parseArgValue
  # check if $option is present in argsLine. If found, the successive element
  # is set in a variable name $value
  # return $argsLine without $option
  proc parseArgValue { argsLine option value } {
    set optionIndex [lsearch $argsLine $option]
    if {$optionIndex > -1} {
      set tempName [lindex $argsLine [expr {$optionIndex + 1}]]
      if {0 != [string length $tempName]} {
        upvar $value valueBind
        set valueBind $tempName
        return [lreplace $argsLine $optionIndex [expr {$optionIndex + 1}]]
      } else {
        return [lreplace $argsLine $optionIndex $optionIndex ]
      }
    }
    return $argsLine
  }

  # -----------------------------------------------------------------------------
  ## parseArgFlag
  # check if $option is present in argsLine. If found, the $value is set to 1
  # 0 otherwise
  # return $argsLine without $option
  proc parseArgFlag { argsLine option flag } {
    upvar $flag valueBind
    set optionIndex [lsearch $argsLine $option]
    if {$optionIndex > -1} {
        set valueBind 1
        return [lreplace $argsLine $optionIndex $optionIndex ]
    }

    set valueBind 0
    return $argsLine
  }

  # ==============================================================================
  ## cleanDir
  # Clean the files inside a directory additional arguments are not deleted
  # ------------------------------------------------------------------------------
  proc cleanDir { path {KeptFiles ""} } {
    ::fwk::printInfo "Cleaning $path"
    if {[file exists $path]} {
      set curDir [pwd]
      cd $path
      set fileslist [glob -nocomplain -directory . -tails *]

      foreach KeptFile $KeptFiles {
        puts "  Keeping $KeptFile"
        regsub -all $KeptFile $fileslist "" fileslist
      }
      foreach file $fileslist {
        file delete -force $file
      }
      cd $curDir
    }
  }

}

proc ::fwk::utils::findFiles { baseDir pattern } {
  set dirs [ glob -nocomplain -types d [ file join $baseDir * ] ]
  set files {}
  foreach dir $dirs {
    set curFile [concat [findFiles $dir $pattern ] ]
    if { $curFile != "" } {
      lappend files $curFile
    }
  }
  set curFile [glob -nocomplain -types f [ file join $baseDir $pattern]]
  if { $curFile != "" } {
    lappend files $curFile
  }
  return $files
}

#	Implementation of grep based on Tcler's Wiki.
# return list of matched lines
proc ::fwk::utils::grepFiles {pattern filenames} {
  set result [list]
  foreach filename $filenames {
    set file [open $filename r]
    set lnum 0
    while {[gets $file line] >= 0} {
      incr lnum
      if {[regexp -- $pattern $line]} {
        lappend result "${line}"
      }
    }
    close $file
  }
  return $result
}

## list all namespaces
proc ::fwk::utils::listns {{parentns ::}} {
  set result [list]
  foreach ns [namespace children $parentns] {
    eval lappend result [::fwk::utils::listns $ns]
    lappend result $ns
  }
  return $result
}

# check if docker image with given name/ID exists
proc ::fwk::utils::existsDockerName {dockerName} {
  set cmdToRun \
    [list \
       docker inspect --type=image --format=""  \
       $dockerName
      ]
  if { [catch { eval exec $cmdToRun } resulttext] } {
    return 0
  } else {
    return 1
  }
}

# include color grep to print color regexp to console
namespace eval ::fwk::utils::cgrep {
  sourceFwkFile cgrep.tcl
}

proc ::fwk::utils::cgrep {lines args} {
  ::fwk::utils::cgrep::main $lines $args
}

proc ::fwk::utils::cprint {message argv} {
  global ColorTerminal
  if {$ColorTerminal == 0 } {
    puts $message
  } else {
    set args [::fwk::utils::cgrep::process_args $argv]
    puts [::fwk::utils::cgrep::render_line $message \
            [::fwk::utils::cgrep::resequence \
               [::fwk::utils::cgrep::get_matches $message $args]]]
  }
}

# gues source type based on source file extention
proc ::fwk::utils::getSrcType {filePath} {
  set ext [file extension $filePath]
  return [string range $ext 1 end]
}

# unify source type string for all tools
proc ::fwk::utils::setSrcType {type filePath} {

  if { $type == "" } {
    set type [::fwk::utils::getSrcType ${filePath}]
  }
  # improve with the type lists/enumerations
  switch -regexp [string tolower $type] {
    "^vhdl?\$" {
      return "vhdl"
    }
    "^vhdl? ?(20)?08\$" {
      return "vhdl2008"
    }
    "^v(erilog)?\$" {
      return "verilog"
    }
    "^systemverilog|^sv\$" {
      return "sv"
    }
    "^xdc\$" {
      return "xdc"
    }
    "^ucf\$" {
      return "ucf"
    }
    "^tcl_?cstr\$" {
      # tcl as constrain file
      return "tcl_cstr"
    }
    "^tcl\$" {
      return "tcl"
    }
    "^vivadotcl\$" {
      return "vivado_tcl"
    }
    "^vivadobd\$" {
      return "vivado_bd"
    }
    "pythonpath" {
      return "python_path"
    }
    "sources" {
      return "sources"
    }
    "headers|includes" {
      return "includes"
    }
    "^dtsi$" {
      return "dtsi"
    }
    "^dts_patch$" {
      return "dts_patch"
    }
    default {
      #do nothing
      # TODO: create list of all suppored file and add checking
      # for now just return if no check is needed
      return [string tolower $type]
      # ::fwk::printError "Not known file type by FWK:\nType $type\nFile $filePath"
      # ::fwk::exit -1
    }
  }
}

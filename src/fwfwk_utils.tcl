# -------------------------------------------------------------------------------
# --          ____  _____________  __                                          --
# --         / __ \/ ____/ ___/\ \/ /                 _   _   _                --
# --        / / / / __/  \__ \  \  /                 / \ / \ / \               --
# --       / /_/ / /___ ___/ /  / /               = ( M | S | K )=             --
# --      /_____/_____//____/  /_/                   \_/ \_/ \_/               --
# --                                                                           --
# -------------------------------------------------------------------------------
# -- Copyright (c) 2021 DESY
# -------------------------------------------------------------------------------
# -- Date        Version  Author               Description
# -- 2021-06-07  0.1      Andrea Bellandi      Created
# -------------------------------------------------------------------------------
#
# define firmware framework namespace
# -------------------------------------------------------------------------------

## utils namespace
# contains common utilities for internal use

namespace eval ::fwfwk::utils {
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
    puts "-------------------------------------------------\n"
    puts "INFO: Cleaning $path \n"
    puts "-------------------------------------------------\n"
    if {[file exists $path]} {
      set curDir [pwd] 
      cd $path
      set fileslist [glob -nocomplain -directory . -tails *]
      
      foreach KeptFile $KeptFiles {
        puts "INFO: Keeping $KeptFile"
        regsub -all $KeptFile $fileslist "" fileslist
      }

      foreach file $fileslist {
        puts "INFO: Deleting $file \n"
        file delete -force $file
      }
      cd $curDir
    }
  }

}

proc ::fwfwk::utils::findFiles { baseDir pattern } {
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

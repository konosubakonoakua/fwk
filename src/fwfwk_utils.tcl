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
  ## argParseValue
  # checks if $option is present in argsLine. If found, the successive element
  # is set in a variable name $value  
  # return $argsLine without $option
  proc argParseValue { argsLine option value } {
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
  ## argParseFlag
  # checks if $option is present in argsLine. If found, the $value is set to 1
  # 0 otherwise
  # return $argsLine without $option
  proc argParseFlag { argsLine option flag } {
    upvar $flag valueBind
    set optionIndex [lsearch $argsLine $option]
    if {$optionIndex > -1} {
        set valueBind 1
        return [lreplace $argsLine $optionIndex $optionIndex ]
    }

    set valueBind 0
    return $argsLine
  }

  # -----------------------------------------------------------------------------  
  ## iterateModules
  # executes the code block $script in all defined module namespaces. The root
  # namespace is $namespace
  proc iterateModules {nspace script} {
  
    foreach ns [namespace children $nspace] {
      ::fwfwk::utils::iterateModules $ns $script
    }
    
    if { [info exists ${nspace}::IsFwModule] } {
      set curDir [pwd]
      if { [info exists ${nspace}::TclPath] } { 
        cd [subst $${nspace}::TclPath]
      }
      
      namespace eval $nspace $script
      
      cd $curDir
    }
  }
}


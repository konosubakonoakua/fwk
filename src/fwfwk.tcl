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
# -- 2019-12-22  0.1      Lukasz Butkowski     Created
# -------------------------------------------------------------------------------
#
# define firmware framework namespace
# -------------------------------------------------------------------------------

# ==============================================================================
# --------------------------------------------------------------------
# main framework namespace
# consist of namespace variables and procedures
# --------------------------------------------------------------------
namespace eval ::fwfwk {

  # main framework variables
  variable ProjectPath

  variable ProjectName
  variable ProjectConf
  variable BspName
  variable BspConf
  variable BspTcl
  variable AppName
  variable AppConf
  variable AppTcl
  variable ToolType

  variable PrjPath
  variable PrjBuildName
  variable PrjBuildPath

  variable NamespacesList {}

  # ==============================================================================
  # addFwModule -
  #   adds firmware module to the fwfwk namespace
  #   creates a new namespace under ::fwfwk::src::{ModuleName} with dedicated procedures
  #   as well sources provided module TclFile
  # Arguments:
  #   ModuleName   name of the module, this wil give name to new namespace
  #   TclFile      module Tcl file to be sourced under module namespace
  # Return:
  # --------------------------------------------------------------------

  proc addFwModule {ns ModuleName TclFile} {}

  # ==============================================================================
  # createNamespacesList -
  #   create a list of available namespaces under ::fwfwk::NamespacesList
  #   default namespace ::fwfwk
  # --------------------------------------------------------------------

  proc createNamespacesList {{ns ::fwfwk}} {}

  # ==============================================================================
  # loadProjectInfo -
  #   loads project information and configuration form the provided config file cfgFile
  # --------------------------------------------------------------------

  proc loadProjectInfo {cfgFile} {}

  # ==============================================================================
  # printProjectInfo - prints to output main project settings
  # --------------------------------------------------------------------

  proc printProjectInfo {} {}


  # ==============================================================================
  # setSources -
  #   executes addSources procedure from all namespacess
  #   recursively from last children to parent
  # ------------------------------------------------------------------------------
  proc setSources {} {}

  # ==============================================================================
  # setProperties -
  #   executes addSources procedure from all namespacess
  #   recursively from last children to parent
  # ------------------------------------------------------------------------------
  proc setProperties {} {}

  # ==============================================================================
  # addSourcess - add sources to project in selected namespaces
  #   it uses ToolType variable to run tool depended procedure
  # Argument:
  #   namespaces - namespace where the list of sources is located
  #   args - variable name with sources list and additional arguments
  #          to pass to the tool procedure like "-fileset test"
  # --------------------------------------------------------------------

  proc addSourcess {{ns ::} args} {}

}


# ==============================================================================
proc ::fwfwk::addFwModule {ns ModuleName TclFile} {

  # check if Tcl file exist before creating new namespace
  # set tclfile to temp to be accessible for created namespace
  if { [ file isfile $TclFile ] }  {
    set ::fwfwk::tmp $TclFile
    puts "1 $::fwfwk::tmp"
  } elseif { [ file isfile $::fwfwk::ProjectPath/$TclFile ] } {
    set ::fwfwk::tmp $::fwfwk::ProjectPath/$TclFile
    puts "2 $::fwfwk::tmp"
  } else {puts "\n# WARNING: ${ns}::${ModuleName} cannot open Tcl [file normalize $TclFile], namespace not created\n"}


  # create namespace for the module
  namespace eval ${ns}::${ModuleName} {

    variable Config

    variable Vhdl {}
    variable Vhdl08 {}
    variable Verilog {}
    variable Sv {}
    variable Ucf {}
    variable Ngc {}
    variable Xdc {}

    variable TclFile {}

    variable CurrentNamespace {}


    set CurrentNamespace [namespace current]

    # aliases to ::fwfwk function to be available in new namespace
    interp alias {}  ${CurrentNamespace}::addFwModule {} ::fwfwk::addFwModule ${CurrentNamespace}
    interp alias {}  ${CurrentNamespace}::setSrc {} ::fwfwk::setSrc ${CurrentNamespace}
    interp alias {}  ${CurrentNamespace}::addSourcess {} ::fwfwk::addSourcess ${CurrentNamespace}
    interp alias {}  ${CurrentNamespace}::parseVhdlConfigFile {} ::fwfwk::parseVhdlConfigFile ${CurrentNamespace}

    # source module tcl file, check absolute and relative path
    set TclFile $::fwfwk::tmp

    source $TclFile

    # run init procedure in namespace if exists
    if { [llength [namespace which ${CurrentNamespace}::init]] } { ${CurrentNamespace}::init }

    puts "# INFO: Creating namespace [namespace current]"

  }

}


# ==============================================================================
proc ::fwfwk::setSrc {ns srcList src} {
  # set curDir [pwd]
  # puts [file dirname [subst $${ns}::TclFile]]
  # cd $::fwfwk::ProjectPath/[file dirname [subst $${ns}::TclFile]]
  # puts [file normalize $src]
  variable ${ns}::${srcList}
  lappend ${ns}::${srcList} $src
}


# ==============================================================================
proc ::fwfwk::loadProjectInfo {cfgFile} {

  puts "# INFO: Getting default project configuration from: defult.cfg"

  set configFile [file join .. ..  cfg default.cfg]
  if {[file exists $configFile]} {
    set Cfg [open $configFile r]
    while { [gets $Cfg line] >= 0 } {
      set match [regexp {^(?!#\n)(\w+)\s*=\s*(.*)$} $line totalmatch name value]
      if {1 == $match} {
        set $name  $value
        set ::fwfwk::$name $value
        # puts "::fwfwk::$name $value [namespace which -variable ::fwfwk::$name]"
      }
    }

  } else  {
    return 1
  }

  # updating default configuration with changed config
  if { "defult.cfg" != $configFile } {
    puts "# INFO: Getting project configuration from: $cfgFile"

    set configFile [file join .. ..  cfg $cfgFile]
    if {[file exists $configFile]} {
      set Cfg [open $configFile r]
      while { [gets $Cfg line] >= 0 } {
        set match [regexp {^(?!#\n)(\w+)\s*=\s*(.*)$} $line totalmatch name value]
        if {1 == $match} {
          set $name  $value
          set ::fwfwk::$name $value
        }
      }

    } else  {
      return 1
    }

  }

  # project conf based on conf file name
  set ::fwfwk::ProjectConf [file rootname $cfgFile]

  set ::fwfwk::PrjBuildName ${::fwfwk::ProjectName}_${::fwfwk::ProjectConf}
  set ::fwfwk::PrjPath      [file join $::fwfwk::ProjectPath prj]
  set ::fwfwk::PrjBuildPath [file join $::fwfwk::PrjPath $::fwfwk::PrjBuildName]

  # set library path
  if {![llength [namespace which -variable ::fwfwk::LibPath]]} {
    # if variable does not exists
    # set default lib path
    set ::fwfwk::LibPath ${::fwfwk::ProjectPath}/src/lib
    # if path does not exist
  } elseif {![file exists ${::fwfwk::ProjectPath}/${::fwfwk::LibPath} ]} {
    # set default lib path
    set ::fwfwk::LibPath ${::fwfwk::ProjectPath}/src/lib
  } else {
    set ::fwfwk::LibPath  ${::fwfwk::ProjectPath}/${::fwfwk::LibPath}
  }

}



# ==============================================================================
# source modules Tcls files
# -----------------------------------------------------------------------------
proc ::fwfwk::addBspApp {} {

  ::fwfwk::addFwModule src bsp $::fwfwk::BspTcl
  ::fwfwk::addFwModule src app $::fwfwk::AppTcl
  ::fwfwk::createNamespacesList ::fwfwk

}

# ==============================================================================
proc ::fwfwk::createNamespacesList {{namespace ::}} {

  foreach ns [namespace children $namespace] {
    ::fwfwk::createNamespacesList ${ns}
  }
  lappend ::fwfwk::NamespacesList $namespace
}

# ==============================================================================
# executes addSources procedure from all namespacess
# recursively from last children to parent
# ------------------------------------------------------------------------------
proc ::fwfwk::setSources {} {

  foreach ns $::fwfwk::NamespacesList {
    if { [llength [namespace which ${ns}::setSources]] && ${ns} != "::fwfwk" } {
      puts "# INFO: executing ${ns}::setSources"
      namespace eval ${ns} {
        setSources
      }
    }
  }

}

# ==============================================================================
# executes setProperties procedure from all namespacess
# recursively from last children to parent
# ------------------------------------------------------------------------------
proc ::fwfwk::setProperties {} {

  foreach ns $::fwfwk::NamespacesList {
    if { [llength [namespace which ${ns}::setProperties]] && ${ns} != "::fwfwk" } {
      puts "# INFO: executing ${ns}::setProperties"
      namespace eval ${ns} {
        setProperties
      }
    }
  }
}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addSourcess {{ns ::} args} {

  set argsIndex 0

  # check first argument is relative namespacess
  if {[namespace exists  ${ns}::[lindex $args 0]] } {
    set ns ${ns}::[lindex $args 0]
    set argsIndex 1
  }
  # check first argument is absolute namespacess
  if {[namespace exists  [lindex $args 0]] } {
    set ns [lindex $args 0]
    set argsIndex 1
  }

  puts "# INFO: executing ::fwfwk::addSourcess in ${ns} with $::fwfwk::ToolType"

  set srcVarName ""
  foreach arg $args {
    if {[llength [namespace which -variable ${ns}::${arg}]]} {
      set srcVarName $arg
    }
  }
  # exit if variable exists
  if {![llength [namespace which -variable ${ns}::${srcVarName}]]} {
    puts "# ERROR: ::fwfwk::addSourcess  $args variable does not exist in $ns"; return;}


  # remove variable name and ns from additional args
  set varIndex [lsearch $args $srcVarName]
  if {$varIndex > -1} {
    set args [lreplace $args $varIndex $varIndex]
    set args [lrange $args $argsIndex end]
  }

  # go to namespace tcl file location
  set curDir [pwd]
  cd [file dirname [file normalize [subst $${ns}::TclFile]]]

  # normalize sources path
  foreach src [subst $${ns}::${srcVarName}] {
    lappend sources [file normalize "$src"]
  }

  variable ToolType
  #::fwfwk::${ToolType}::addSourcess $args [subst $${ns}::${srcVarName}]
  ::fwfwk::${ToolType}::addSourcess $args $sources
  cd $curDir

}

# ==============================================================================
# print project info
# ------------------------------------------------------------------------------
proc ::fwfwk::printProjectInfo {} {

  puts "# INFO: Loaded Configuration:"
  puts "ProjectName : $::fwfwk::ProjectName "
  puts "ProjectConf : $::fwfwk::ProjectConf "
  puts "BspName     : $::fwfwk::BspName "
  puts "BspConf     : $::fwfwk::BspConf "
  puts "BspTcl      : $::fwfwk::BspTcl  "
  puts "AppName     : $::fwfwk::AppName "
  puts "AppConf     : $::fwfwk::AppConf "
  puts "AppTcl      : $::fwfwk::AppTcl  "
  puts "ToolType    : $::fwfwk::ToolType"

}

# ==============================================================================
# returns constant variables in indexed array
# ------------------------------------------------------------------------------
proc ::fwfwk::parseVhdlConfigFile {ns varName vhdlFile} {

  set name {}
  set type {}
  set value {}

  puts "# INFO: parsing vhdl configuration file $vhdlFile into ${ns}::${varName}"

  set curDir [pwd]
  cd [file dirname [file normalize [subst $${ns}::TclFile]]]
  set vhdlFile [file normalize "$vhdlFile"]
  cd $curDir

  if {[ file isfile $vhdlFile ]} {
    set Cfg [open $vhdlFile r]
    while { [gets $Cfg line] >= 0 } {
      set match [regexp -expanded {(^\s*\t*--.*)} $line]
      if {1 != $match} {
        set match [regexp {(CON_\w+).*:.*(integer|natural).*:=\s*([\d\(\)\+\-\*\/\.]+)\s*;(.*)} $line totalmatch name type value]
        if {1 == $match} {
          set Constants($name) [ expr $value ]
        }
        set match [regexp {(CON_\w+).*:.*(string).*:=.*\"(.*)\".*} $line totalmatch name type value]
        if {1 == $match} {
          set Constants($name) $value
        }
      } else {
        #puts "Line is commented: $line";
      }
    }
    array set ${ns}::${varName} [array get Constants]
    return [array get Constants]
    close $Cfg
  } else { puts "# WARNING: ::fwfwk::parseVhdlConfigFile cannot open $vhdlFile" }
  return
}

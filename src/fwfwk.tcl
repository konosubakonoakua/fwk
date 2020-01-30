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
## main framework namespace
# consist of namespace variables and procedures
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

  variable VerMajor 0
  variable VerMinor 0
  variable VerPatch 0
  variable VerCommits 0
  variable VerCsh 0
  variable VerString ""

  # ==============================================================================
  ## @brief
  # addFwModule {ns ModuleName TclFile}
  #   adds firmware module to the fwfwk namespace
  #   creates a new namespace under ::fwfwk::src::{ModuleName} with dedicated procedures
  #   as well sources provided module TclFile
  # @param  ns   name of the namespace where mosule shoudl be included
  # @param  ModuleName   name of the module, this wil give name to new namespace
  # @param  TclFile      module Tcl file to be sourced under module namespace
  #
  proc addSrcModule {ns ModuleName TclFile} {}

  # ==============================================================================
  ##   create a list of available namespaces under ::fwfwk::NamespacesList
  #   default namespace ::fwfwk
  #
  proc createNamespacesList {{ns ::fwfwk}} {}

  # ==============================================================================
  ## loadProjectInfo::
  #   loads project information and configuration form the provided config file cfgFile
  #
  proc loadProjectInfo {cfgFile} {}

  # ==============================================================================
  ## printProjectInfo:: prints to output main project settings
  #
  proc printProjectInfo {} {}


  # ==============================================================================
  ## setSources::
  #   executes addSources procedure from all namespacess
  #   recursively from last children to parent
  #
  proc setSources {} {}

  # ==============================================================================
  ## setProperties::
  #   executes addSources procedure from all namespacess
  #   recursively from last children to parent
  #
  proc setProperties {} {}

  # ==============================================================================
  ## addSourcess:: add sources to project in selected namespaces
  #   it uses ToolType variable to run tool depended procedure
  # Argument:
  #   namespaces - namespace where the list of sources is located
  #   args - variable name with sources list and additional arguments
  #          to pass to the tool procedure like "-fileset test"
  #
  proc addSourcess {{ns ::} args} {}

  # ==============================================================================
  ## @brief
  # getVersions::
  # based on git tag sets VerMajor VerMinor VerPatch VerCsh VerCommits
  proc getVersions {{ns ::}} {}

}


# ==============================================================================
proc ::fwfwk::addSrcModule {ns ModuleName TclFile} {

  # check if Tcl file exist before creating new namespace
  # set tclfile to temp to be accessible for created namespace
  if { [ file isfile $TclFile ] }  {
    set ::fwfwk::tmp $TclFile
  } elseif { [ file isfile $::fwfwk::ProjectPath/$TclFile ] } {
    set ::fwfwk::tmp $::fwfwk::ProjectPath/$TclFile
  } else {
    puts "\n# WARNING: ${ns}::${ModuleName} cannot open Tcl file, namespace not created\n"
    return 0
  }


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

    variable VerMajor 0
    variable VerMinor 0
    variable VerPatch 0
    variable VerCommits 0
    variable VerCsh 0

    set CurrentNamespace [namespace current]

    # aliases to ::fwfwk function to be available in new namespace
    interp alias {}  ${CurrentNamespace}::addSrcModule {} ::fwfwk::addSrcModule ${CurrentNamespace}
    interp alias {}  ${CurrentNamespace}::setSrc {} ::fwfwk::setSrc ${CurrentNamespace}
    interp alias {}  ${CurrentNamespace}::addSourcess {} ::fwfwk::addSourcess ${CurrentNamespace}
    interp alias {}  ${CurrentNamespace}::parseVhdlConfigFile {} ::fwfwk::parseVhdlConfigFile ${CurrentNamespace}
    interp alias {}  ${CurrentNamespace}::getVersion {} ::fwfwk::getVersion ${CurrentNamespace}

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

  global excutionFolder

  set configFile [file join $::fwfwk::ProjectPath cfg default.cfg]
  puts "# INFO: Getting default project configuration from: default.cfg"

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

  # check provided cfgFile
  if {[file exists $excutionFolder/$cfgFile]} { # if provided in relation to execution folders
    set cfgFile $excutionFolder/$cfgFile
  } elseif {[file exists $cfgFile]} { # if provided in absolute path
  } else { # file do not exist
    puts "# ERROR: $cfgFile does not exist"
    exit -1
  }

  # updating default configuration with changed config
  if { [file normalize $configFile] != [file normalize $cfgFile]  } {
    puts "# INFO: Getting project configuration from: $cfgFile"

    set Cfg [open $cfgFile r]
    while { [gets $Cfg line] >= 0 } {
      set match [regexp {^(?!#\n)(\w+)\s*=\s*(.*)$} $line totalmatch name value]
      if {1 == $match} {
        set $name  $value
        set ::fwfwk::$name $value
      }
    }

  }

  set ::fwfwk::PrjBuildName ${::fwfwk::ProjectName}_${::fwfwk::ProjectConf}
  set ::fwfwk::PrjPath      [file join $::fwfwk::ProjectPath prj]
  set ::fwfwk::PrjBuildPath [file join $::fwfwk::PrjPath $::fwfwk::PrjBuildName]

  set ::fwfwk::SrcPath ${::fwfwk::ProjectPath}/src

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

  ::fwfwk::addSrcModule src bsp $::fwfwk::BspTcl
  ::fwfwk::addSrcModule src app $::fwfwk::AppTcl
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
      # go to namespace tcl file location (sources have relative path to tcl)
      set curDir [pwd]
      cd [file dirname [file normalize [subst $${ns}::TclFile]]]

      namespace eval ${ns} { 
        setSources
      }

      cd $curDir

    }
  }

}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::getVersion {ns} {

  variable VerMajor
  variable VerMinor
  variable VerPatch
  variable VerCommits
  variable VerCsh
  variable VerString

  # go to namespace tcl file location (sources have relative path to tcl)
  set curDir [pwd]
  if {[llength [namespace which -variable ${ns}::TclFile]]} {
    cd [file dirname [file normalize [subst $${ns}::TclFile]]]
  } else {
    cd $::fwfwk::ProjectPath
  }

  set rc [catch {set gitinfo [exec git describe]} msg]
  if { $rc != 0 } {
    # if no tags use commit count for HEAD
    set rc [catch {set gitinfo [exec git rev-list HEAD --count]} msg]
    set VerMajor 0
    set VerMinor 0
    set VerPatch 0
    set VerCommits $msg
  } else {
    regexp {.*(\d+)\.(\d+)\.(\d+)[-]*(\d*).*} $msg match VerMajor VerMinor VerPatch VerCommits  
  }

  set VerCsh [exec git rev-parse --short HEAD]

  cd $curDir

  set VerString "$VerMajor.$VerMinor.$VerPatch-$VerCommits-g$VerCsh"

}
# ==============================================================================
## @brief executes setProperties procedure from all namespacess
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
  set sources {}

  # check if first argument is relative namespacess
  if {[namespace exists  ${ns}::[lindex $args 0]] } {
    set ns ${ns}::[lindex $args 0]
    set argsIndex 1
  }
  # check if first argument is absolute namespacess
  if {[namespace exists  [lindex $args 0]] } {
    set ns [lindex $args 0]
    set argsIndex 1
  }

  set srcVarName ""
  foreach arg $args {
    if {[llength [namespace which -variable ${ns}::${arg}]]} {
      set srcVarName $arg
    }
  }
  # exit if variable exists
  if {![llength [namespace which -variable ${ns}::${srcVarName}]]} {
    return -code error "# ERROR: ::fwfwk::addSourcess  $args variable does not exist in $ns" }


  # remove variable name and ns from additional args
  set varIndex [lsearch $args $srcVarName]
  if {$varIndex > -1} {
    set args [lreplace $args $varIndex $varIndex]
    set args [lrange $args $argsIndex end]
  }

  # get namespace and variable name in case srcVarName has relative namespace
  set nsq [namespace qualifiers ${ns}::${srcVarName}]
  set nst [namespace tail ${ns}::${srcVarName}]

  # go to namespace tcl file location (sources have relative path to tcl)
  set curDir [pwd]

  cd [file dirname [file normalize [subst $${nsq}::TclFile]]]

  # normalize sources path
  foreach src [subst $${ns}::${srcVarName}] {
    lappend sources [file normalize "$src"]
  }
  if { ![llength $sources] } {
    return -code error "#  ERROR: ::fwfwk::addSourcess ${ns}::${srcVarName} variable empty\n"
  }

  puts "# INFO: executing ::fwfwk::addSourcess in ${ns}::${srcVarName} with $::fwfwk::ToolType"

  variable ToolType
  ::fwfwk::${ToolType}::addSourcess $args $sources
  cd $curDir

}

# ==============================================================================
## print project info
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
  puts "Project Version: $::fwfwk::VerString"

}

# ==============================================================================
## returns constant variables in indexed array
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
        set match [regexp {constant\s+(\w+).*:.*(integer|natural).*:=\s*([\d\(\)\+\-\*\/\.]+)\s*;(.*)} $line totalmatch name type value]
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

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
# --! @file    fwfwk_rust_hdl.tcl
# --! @author  Lukasz Butkowski  <lukasz.butkowski@desy.de>
# --! @created 2021-03-17
# -------------------------------------------------------------------------------
# @description:
#
# rust_hdl script for firmware Framework,
# contains procedures for rust_hdl tool
# -------------------------------------------------------------------------------

# ==============================================================================
# namespace definition
namespace eval ::fwfwk::rust_hdl {
  array set SourcesArray {}
  variable LibList {}
}

# ==============================================================================
proc ::fwfwk::rust_hdl::main {command} {
  puts "\n--------------------------------------------------------------------------------"
  puts "-- running ::fwfwk::rust_hdl::main                                            --"
  puts "--------------------------------------------------------------------------------"

  switch $command {
    "create" { create }
    default  { puts "\n# ERROR: ::fwfwk::rust_hdl::main Unrecognized command: $command"}
  }

}

# ==============================================================================
proc ::fwfwk::rust_hdl::create {} {

  ::fwfwk::setSources
  ::fwfwk::doOnCreate

  set rustTomlFile [open ${::fwfwk::ProjectPath}/vhdl_ls.toml w]

  puts $rustTomlFile "\[libraries\]"

  foreach { lib sourcess } [ array get ::fwfwk::rust_hdl::SourcesArray ] {
    puts $rustTomlFile "${lib}.files = \["

    foreach src $sourcess {
      puts $rustTomlFile "\'$src\',"
    }
    puts $rustTomlFile "\]"
  }
  close $rustTomlFile
  puts "-- created vhdl_ls.toml file in project root"

}

# ==============================================================================
proc ::fwfwk::rust_hdl::addSources {args srcList} {

  # default library work
  set library work

  set optionIndex [lsearch $args "-lib"]
  if {$optionIndex > -1} {
    set tempName [lindex $args [expr {$optionIndex + 1}]]
    if {0 != [string length $tempName]} {
      set library $tempName

      set args [lreplace $args $optionIndex [expr {$optionIndex + 1}]]
    } else { set args [lreplace $args $optionIndex $optionIndex ]}
  }

  foreach src $srcList {
    lappend ::fwfwk::rust_hdl::SourcesArray($library) $src
  }

}


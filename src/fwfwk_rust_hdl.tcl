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
  
  return 0
}

# ==============================================================================
proc ::fwfwk::rust_hdl::create {} {

  ::fwfwk::setSources
  ::fwfwk::doOnCreate

  set rustTomlFile [open ${::fwfwk::ProjectPath}/vhdl_ls.toml w]

  puts $rustTomlFile "\[libraries\]"

  ::fwfwk::rust_hdl::addToolLibraries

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
# add tool libraries based on availability in the environment paths
proc ::fwfwk::rust_hdl::addToolLibraries {} {
  set path ''

  # Xilinx ISE
  if { [info exists ::env(XILINX)] } {
    set path "$::env(XILINX)/vhdl/src"
    if { [file exists $path]} {
      lappend ::fwfwk::rust_hdl::SourcesArray(unisim) $path/unisims/unisim_VCOMP.vhd
      lappend ::fwfwk::rust_hdl::SourcesArray(unisim) $path/unisims/unisim_VPKG.vhd
      lappend ::fwfwk::rust_hdl::SourcesArray(unimacro) $path/unimacro/unimacro_VCOMP.vhd
    }
  }

  # Xilinx Vivado
  if { [info exists ::env(XILINX_VIVADO)] } {
    set path "$::env(XILINX_VIVADO)/data/vhdl/src"
    if { [file exists $path]} {
      lappend ::fwfwk::rust_hdl::SourcesArray(unisim) $path/unisims/unisim_VCOMP.vhd
      lappend ::fwfwk::rust_hdl::SourcesArray(unisim) $path/unisims/unisim_VPKG.vhd
      lappend ::fwfwk::rust_hdl::SourcesArray(unimacro) $path/unimacro/unimacro_VCOMP.vhd
    }
  }

  # if { [file exists $path]} {
  #   puts "Found $path"
  #   foreach library [glob -directory $path -tails -types d *] {
  #     #puts $library
  #     set files [concat [glob -directory ${path}/${library} -nocomplain -types f *.vhd]]
  #     foreach libFile $files { 
  #       lappend ::fwfwk::rust_hdl::SourcesArray($library) $libFile
  #     }
  #   }
  # }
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
    # Currently Rust HDL supports VHDL only
    set ext [file extension $src]
    if { $ext == ".vhd" } {
      lappend ::fwfwk::rust_hdl::SourcesArray($library) $src
    }
  }

}

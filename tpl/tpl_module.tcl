# Main tcl for the module:
proc init {} {
## Example #####################################################################
## Source lower hiercary's tcl scripts:
# addSrcModule daq $::fwfwk::SrcPath/mod/daq/tcl/main.tcl
# addSrcModule timing $::fwfwk::SrcPath/mod/timing/tcl/main.tcl
## Parsing the config file 
#   parseVhdlConfigFile Config ../hdl/pkg_app_config_counter.vhd
## Create a revision vhdl for writing revision hash into IBUS register
# genModVerFile VHDL ../hdl/pkg_version.vhd
## Parse the module's configuration VHDL file (eg PKG_APP_CONFIG.vhd)
# set ConfFile ../hdl/pkg_mod_config_default.vhd
# parseVhdlConfigFile Config $ConfFile
################################################################################

}

proc setPrjProperties {} {
## Example #####################################################################
#  set_property part xcku040-ffva1156-1-c [current_project]
#  set_property target_language VHDL [current_project]
#  set_property default_lib work [current_project]
################################################################################

}


proc setSources {} {
## Example #####################################################################
## Include all the sources that this module needs
#  variable Config
#  variable Vhdl
#  variable Ucf
# lappend Vhdl $::fwfwk::LibPath/types/hdl/pkg_types.vhd
## Include version file
# lappend Vhdl  ../hdl/pkg_version.vhd
## Include the constraints 
# lappend Ucf ../ucf/module.ucf
################################################################################

}

proc setProperties {} {
# Example: Add tool dependent project settings #################################
# switch $::fwfwk::ToolType {
#    xise {
#    }
#    planahead {
#    }
#    vivado {
#    }
# }
################################################################################

}

proc setSim {} {
# Example ######################################################################
#  variable SimVhdl
#  lappend SimVhdl ../sim/testbench.vhd
#  lappend SimVhdl ../sim/test_vector.vhd
################################################################################

}

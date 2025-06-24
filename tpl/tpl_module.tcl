###############################################################################
# Main tcl for the module
###############################################################################

# default values
setName ""
 # info
setInfo VENDOR ""
  # default configruation
# setConfig VAR_NAME VALUE

###########################################################
# run on init - tree creation top - bottom
proc doOnInit  {} {
  # sources
  addSource [dict create File "../hdl/*.vhd" Type "VHDL" UsedIn "simulation synthesis"]

  # address space
  # addAddressSpace [dict create Id "module_addr" Type "rdl" File "../rdl/module_addr.rdl" Channel 0]

  # top module
  setTop "module__top"

}
# run post init - bottom -> top
proc doPostInit {} {
}
# run on project creation
proc doOnCreate {} {
}
# run after project creation
proc doPostCreate {} {
}
# run before building project
proc doOnBuild {} {
}
# run after building project
proc doPostBuild {} {
}
# run on project simulation
proc doOnSim {} {
}
# run after simulation ends
proc doPostSim {} {
}

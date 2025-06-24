################################################################################
# Main tcl for project
################################################################################

# run on init - tree creation top - bottom
proc doOnInit  {} {
  #  # dependend modules
  # addModule [dict create InstanceName "BSP"  File "../src/bsp/tcl/main.tcl" ]

  # # address space
  # addAddressSpace [dict create \
  #                    Type "module" \
  #                    Id "BSP" \
  #                    Parent ""]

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

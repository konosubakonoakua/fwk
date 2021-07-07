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
# -- 2019-12-22  0.1      Lukasz Butkowski	   Created
# -------------------------------------------------------------------------------
#
# fwfwk_xise.tcl script for firmware Framework,
# contains procedures for Xilinx ISE project creation and build
# -------------------------------------------------------------------------------

# ==============================================================================
proc testProject {} {
}

# ==============================================================================
proc cleanProject {} {
  # delete existing project files if existing
  set ProjExt [ list ise xise gise ]
  foreach ext $ProjExt {
    set curFile "${::fwfwk::PrjBuildName}.$ext"
    if { [ file exists $curFile ] } {
      file delete -force $curFile
    }
  }

}

# ==============================================================================
proc createProject {} {
  project new $::fwfwk::PrjBuildName
  openProject
}

# ==============================================================================
proc saveProject {} {
  project save
}

# ==============================================================================
proc closeProject {} {
  project close
}

# ==============================================================================
proc openProject {} {

  set Prj ${::fwfwk::PrjBuildName}.xise
  if { ! [ file exists $Prj ] } {
    ## project file isn't there, rebuild it.
    puts "# ERROR: ! Project ${::fwfwk::PrjBuildName} not found. Use create command to recreate it."
    exit -1
  }
  project open $Prj
}

# ==============================================================================
proc addSources {args srcList} {

  # default library work
  set library ""

  # parse the library argument
  set args [::fwfwk::utils::parseArgValue $args "-lib" library]
      
  if { "" != $library } {
    if {[catch { lib_vhdl get $library name } resulttext ]} {
      puts "#INFO: Creating library: $library"
      lib_vhdl new $library
    }

    lappend args -lib_vhdl
    lappend args $library
  }

  foreach src $srcList {
    if { $args == "" } {

      if {[set result [catch {eval xfile add $src} resulttext]]} {
        puts $::errorInfo
        puts "args: $args"
        puts "src : $src "
        exit -2
      }
    } else {

      if {[set result [catch {eval xfile add $src $args} resulttext]]} {
        puts $::errorInfo
        puts "args: $args"
        puts "src : $src "
        exit -2
      }
    }
  }
}


# ==============================================================================
proc buildProject {args} {
  
  # ------------------------------------------------------------------
  # compilation
  set task "Generate Programming File"
  puts "# Running '$task'"

  set result [ process run "$task" ]
  # check process status (and result)
  set tskstatus [ process get $task status ]
  puts "Task '$task' Status: $tskstatus , result: $result"
  # if { ( ( $status != "up_to_date" ) && } -- problem with multiple project on the same source
  if { $tskstatus == "errors" || \
      $tskstatus == "never_run" || \
      ! $result  } {
    puts "# ERROR: $::fwfwk::PrjBuildName $task run failed, check run output for details.\n"
    exit -1
  }
  # ERROR check. check if other process were successful in case generate is out of date ?
  if { $tskstatus == "out_of_date" } {
    set tskstatus [ process get "Synthesize" status ]
    if { $tskstatus == "errors" } {
      puts "# ERROR:! $::fwfwk::PrjBuildName $task run failed because of XST process, check output for details. !\n"
      exit -1 }
    set tskstatus [ process get "Translate" status ]
    if { $tskstatus == "errors" } {
      puts "# ERROR:! $::fwfwk::PrjBuildName $task run failed because of Translate process, check output for details. !\n"
      exit -1 }
    set tskstatus [ process get "Map" status ]
    if { $tskstatus == "errors" } {
      puts "# ERROR:! $::fwfwk::PrjBuildName $task run failed because of Map process, check output for details. !\n"
      exit -1 }
    set tskstatus [ process get "Place & Route" status ]
    if { $tskstatus == "errors" } {
      puts "# ERROR:! $::fwfwk::PrjBuildName $task run failed because of Place & Route process, check output for details. !\n"
      exit -1 }
  }
  # ------------------------------------------------------------------
  variable Top [ project get top ]
}

# ==============================================================================
proc exportOut {} {
  variable Top
  file copy -force $::fwfwk::PrjBuildPath/${Top}.bit $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.bit
  puts "\n-------------------------------------------------\n"
  puts "BIT file: $Top.bit moved to $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}/${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.bit\n"
}

# ==============================================================================
#! function add .ngc ipcore file,if not exist it is trying to regenerate xco ipcore
proc genAddIP { IpPath } {

  set IpPath [file normalize $IpPath]
  set ipCoreName [file rootname [file tail $IpPath]]
  set ipCoreFile [file tail $IpPath]
  set ipCorePath $::fwfwk::PrjBuildPath/ipcores

  if {[file exists "$ipCorePath/${ipCoreName}/${ipCoreName}.ngc"] } {
    puts "# INFO: adding IP core ${ipCoreName} generated netlist\n $ipCorePath/${ipCoreName}/${ipCoreName}.ngc"
    xfile add "${ipCorePath}/${ipCoreName}/${ipCoreName}.ngc"

  } else {
    puts "\n ! Regenerating core: $ipCoreName !\n"
    set CurrDir [pwd]
    #create IP folder if does not exist
    if {![file exists $ipCorePath ]} {file mkdir $ipCorePath}
    if {![file exists ${ipCorePath}/${ipCoreName} ]} { file mkdir ${ipCorePath}/${ipCoreName}}
    cd ${ipCorePath}/${ipCoreName}
    file copy -force $IpPath ${ipCorePath}/${ipCoreName}/${ipCoreFile}

    set device [ project get device ]
    set speed [ project get speed ]
    set package [ project get package ]
    set lang [ project get "Preferred Language" ]
    source [ findRtfPath "data/projnav/scripts/dpm_cgUtils.tcl" ]
    set result [ run_cg_regen ${ipCoreName} "${device}${speed}${package}" $lang CURRENT ]
    cd $CurrDir

    xfile add "${ipCorePath}/${ipCoreName}/${ipCoreName}.ngc"
    puts "\n# INFO: regeneration of $ipCoreName  is done !\n"

  }
}

# ==============================================================================
#! returns path for xilinx tools based on envarionment variable
proc findRtfPath { relativePath } {
   set xilenv ""
   if { [info exists ::env(XILINX) ] } {
      if { [info exists ::env(MYXILINX)] } {
         set xilenv [join [list $::env(MYXILINX) $::env(XILINX)] $::xilinx::path_sep ]
      } else {
         set xilenv $::env(XILINX)
      }
   }
   foreach path [ split $xilenv $::xilinx::path_sep ] {
      set fullPath [ file join $path $relativePath ]
      if { [ file exists $fullPath ] } {
         return $fullPath
      }
   }
   return ""
}

# ==============================================================================
proc genReport {} {

  # change directory to the current project build
  cd $::fwfwk::PrjBuildPath

  openProject
  variable Top [ project get top ]
  regsub -all {/} $Top "" Top
  project close
  set rc [catch {exec xreport $Top &} msg]

  return rc
}

# ==============================================================================


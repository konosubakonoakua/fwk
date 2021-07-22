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
# Description:
# firmware framework script handling address generation
# -------------------------------------------------------------------------------

namespace eval ::fwfwk::addr {}


# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::main {args} {

  # clear address space before recreating it
  array unset ::fwfwk::AddressSpace

  # initialize ::fwfwk::AddressSpace by adding PROJECT node
  ::fwfwk::addAddressSpace ::fwfwk ::fwfwk::AddressSpace $::fwfwk::ProjectName PROJECT 0 ""

  # iterate over tree
  ::fwfwk::setAddressSpace

  # foreach {key value} [array get ::fwfwk::AddressSpace] {
  #   puts "$key:$value"
  # }
  # generate address tree
  ::fwfwk::addr::genAddrTree

  set AddrType  [lindex $args 0]
  set Separator [lindex $args 1]

  if {![file exists $::fwfwk::ProjectPath/out]} { file mkdir $::fwfwk::ProjectPath/out }
  if {![file exists $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}]} { file mkdir $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName} }

  # select output file, next use in-out converter
  switch $AddrType {
    rdl {
      for {set idx 1} {$idx <= $::fwfwk::AddressSpace(0,ID)} {incr idx} {

        puts "Parsing $idx: $::fwfwk::AddressSpace($idx,Name) :\
              $::fwfwk::AddressSpace($idx,Type):\
              @$::fwfwk::AddressSpace($idx,BaseAddress) :\
              $::fwfwk::AddressSpace($idx,Type)"

        set ParentName [::fwfwk::addr::getParentName $idx $Separator]
        #decode access channel
        set match [regexp {([A-D]*)([0-9]+)} $::fwfwk::AddressSpace($idx,AccessChannel) val mode ch]
        if { $mode == "D" } {
          set accessChannel [expr {13 + $ch}]
        } elseif { $mode == "B" } {
          set accessChannel $ch
        } else {
          set accessChannel 0
        }
        if {![file exists $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.desyrdl]} { file mkdir $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.desyrdl }
        if {![file exists $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.desyrdl/rdl]} { file mkdir $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.desyrdl/rdl }

        set fileNameRdl [file join $::fwfwk::PrjBuildPath ${::fwfwk::PrjBuildName}.desyrdl rdl \
                           $::fwfwk::AddressSpace($idx,Name).rdl]
#                           ${::fwfwk::PrjBuildName}_$::fwfwk::AddressSpace($idx,AccessChannel).rdl]
        set rdlFile [open $fileNameRdl w]

        switch $::fwfwk::AddressSpace($idx,Type) {
          IBUS {
            ::fwfwk::addr::genRdlFromIIFile \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $accessChannel \
              $rdlFile 0 $Separator
          }
          default {
            ::fwfwk::addr::genRdlFromParent \
              $::fwfwk::AddressSpace($idx,Name) \
              $idx \
              $accessChannel \
              $rdlFile
          }
        }

        close $rdlFile
      }
    }
    map {

      set fileNameMapp [file join $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName} ${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.mapp]
      set fileNameMapt [file join $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName} ${::fwfwk::PrjBuildName}_${::fwfwk::VerString}.mapt]
      puts "mmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmm"
      puts "Creating mapp file: $fileNameMapp"
      puts "Creating mapt file: $fileNameMapt"

      set mappfilemapp [open $fileNameMapp w]
      set mappfilemapt [open $fileNameMapt w]
      puts $mappfilemapp "@MAPFILE_REVISION ${::fwfwk::VerString}"
      puts $mappfilemapt "@MAPFILE_REVISION ${::fwfwk::VerString}"
      # iterate over tree
      for {set idx 1} {$idx <= $::fwfwk::AddressSpace(0,ID)} {incr idx} {

        puts "Parsing $idx: $::fwfwk::AddressSpace($idx,Name) :\
              $::fwfwk::AddressSpace($idx,Type):\
              @$::fwfwk::AddressSpace($idx,BaseAddress) :\
              $::fwfwk::AddressSpace($idx,Type)"

        set ParentName [::fwfwk::addr::getParentName $idx $Separator]
        #decode access channel
        set match [regexp {([A-D]*)([0-9]+)} $::fwfwk::AddressSpace($idx,AccessChannel) val mode ch]
        if { $mode == "D" } {
          set accessChannel [expr {13 + $ch}]
        } elseif { $mode == "B" } {
          set accessChannel $ch
        } else {
          set accessChannel 0
        }

        switch $::fwfwk::AddressSpace($idx,Type) {
          IBUS {
            ::fwfwk::addr::genMapFromIIFile \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $accessChannel \
              $mappfilemapp 0 $Separator
            ::fwfwk::addr::genMapFromIIFile \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $accessChannel \
              $mappfilemapt 1 $Separator
          }
          IPX {
            ::fwfwk::addr::genMapFromIPX \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $accessChannel \
              $mappfilemapp 0 $Separator
            ::fwfwk::addr::genMapFromIPX \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $accessChannel \
              $mappfilemapt 1 $Separator
          }
          default {}
        }
      }

      close $mappfilemapp
      close $mappfilemapt
      puts "mmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmm"
    }
    default {
      puts "# ERROR: Not supported option ::fwfwk::addr::main $args"
      exit -7
    }
  }

  return 0
}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::getParentName {idx Separator} {

  set ParentID   $::fwfwk::AddressSpace($idx,Parent)
  if { $ParentID > 0} {
    set NewParentName [::fwfwk::addr::getParentName $ParentID $Separator]
    set ParentName $::fwfwk::AddressSpace($ParentID,Name)
    if {$::fwfwk::AddressSpace($ParentID,Type) != "PROJECT"} {
      if { $NewParentName == "" } {
        set ParentName "$ParentName"
      } else {
        set ParentName "$NewParentName$Separator$ParentName"
      }
      return $ParentName
    } else {
      return ""
    }
  } else {
    return ""
  }

}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genAddrTree {} {
  puts "----------------------------------------------------"
  puts "Address Space Tree:"
  # create Depth key
  set ::fwfwk::AddressSpace(0,Depth) 0
  for {set idx 1} {$idx <= $::fwfwk::AddressSpace(0,ID)} {incr idx} {
    set ::fwfwk::AddressSpace($idx,Depth) 0
  }
  # sort array
  foreach {key value} [array get ::fwfwk::AddressSpace] {
    set curId  [lindex [split $key ,] 0]
    set curKey [lindex [split $key ,] 1]
    lappend la [list  $curId $curKey $value]
  }
  set las [lsort -integer -index 0  $la]
  # calculate depth for each node
  foreach ele $las {
    set curId  [lindex  $ele 0]
    set curKey [lindex  $ele 1]
    # puts "$curId,$curKey: $::fwfwk::AddressSpace($curId,$curKey)"
    if { $curKey == "Parent" } {
      set parentId $::fwfwk::AddressSpace($curId,Parent)
      set parentDepth $::fwfwk::AddressSpace($parentId,Depth)
      set curDepth [expr {$parentDepth +1}]
      set ::fwfwk::AddressSpace($curId,Depth) $curDepth
    }
  }
  # print tree
  foreach ele $las {
    set curId  [lindex  $ele 0]
    set curKey [lindex  $ele 1]
    #puts "$curId,$curKey: $::fwfwk::AddressSpace($curId,$curKey)"
    if { $curKey == "Name" } {
      set curDepth [ expr {$::fwfwk::AddressSpace($curId,Depth) *2}]
      set curName $::fwfwk::AddressSpace($curId,Name)
      set curAddr [format "0x%08x" $::fwfwk::AddressSpace($curId,BaseAddress)]
      set curRange [format "0x%08x" $::fwfwk::AddressSpace($curId,AddressRange)]
      set curCH $::fwfwk::AddressSpace($curId,AccessChannel)
      set curAddrDepth [expr {26-$curDepth}]
      #puts "$::fwfwk::AddressSpace($curId,Parent) -> $::fwfwk::AddressSpace($curId,Depth) -> $curId [lindex $ele 1]"
      puts [format "%*s- %-*s %*s %*s %s" ${curDepth} "+"  24 ${curName} ${curAddrDepth} ${curAddr} 18 ${curRange} ${curCH}]
    }
  }
  puts "----------------------------------------------------"
}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genMapFromIIFile {ParentName ModuleName BaseAddress AddressFile Variables AccessChannel MapFile args} {

  set UseParent [lindex $args 0]
  set Separator [lindex $args 1]

  set regs [parseIIFile $ParentName $ModuleName $BaseAddress $AddressFile $Variables $AccessChannel]

  foreach reg  $regs {
    set type       [lindex $reg 0]
    set ParentName [lindex $reg 1]
    set ModuleName [lindex $reg 2]
    set name       [lindex $reg 3]
    set size       [lindex $reg 4]
    set address    [lindex $reg 5]
    set realsize   [lindex $reg 6]
    set width      [lindex $reg 7]
    set fracbits   [lindex $reg 8]
    set signed     [lindex $reg 9]
    set rwAccess   [lindex $reg 10]

    if { $UseParent == 0  } {
      set putline "${ModuleName}${Separator}${name}"
    } else {
      set putline "${ParentName}${Separator}${ModuleName}${Separator}${name}"
    }
    set  putline [format "%-*s %*s %*s %*s %*s %*s %*s %*s %*s" 60 ${putline} 10 ${size} 12 ${address} 12 ${realsize} 6 ${AccessChannel} 6 ${width} 6 ${fracbits} 4 ${signed} 4 ${rwAccess}]
    puts $MapFile $putline
  }


}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genRdlFromParent {ModuleName Idx AccessChannel RdlFile} {

  puts $RdlFile "\naddrmap $ModuleName {"

  # iterate over tree and find child
  for {set idx 1} {$idx <= $::fwfwk::AddressSpace(0,ID)} {incr idx} {
    if {$::fwfwk::AddressSpace($idx,Parent) == $Idx } { # found child
      puts $RdlFile "  $::fwfwk::AddressSpace($idx,Name) $::fwfwk::AddressSpace($idx,Name) @$::fwfwk::AddressSpace($idx,BaseAddress) ;"
    }
  }

  puts $RdlFile "}"

}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genRdlFromIIFile {ParentName ModuleName BaseAddress AddressFile Variables AccessChannel RdlFile args} {

  set UseParent [lindex $args 0]
  set Separator [lindex $args 1]

  set regs [parseIIFile $ParentName $ModuleName $BaseAddress $AddressFile $Variables $AccessChannel]

  puts $RdlFile "addrmap $ModuleName {"

  foreach reg  $regs {
    set type       [lindex $reg 0]
    set ParentName [lindex $reg 1]
    set ModuleName [lindex $reg 2]
    set name       [lindex $reg 3]
    set size       [lindex $reg 4]
    set address    [lindex $reg 5]
    set realsize   [lindex $reg 6]
    set width      [lindex $reg 7]
    set fracbits   [lindex $reg 8]
    set signed     [lindex $reg 9]
    set swAccess   [lindex $reg 10]
    set hwAccess   [lindex $reg 11]

    # decode access mode
    if { $swAccess == "ro" } { set swAccess "r"}
    if { $swAccess == "wo" } { set swAccess "w"}
    if { $hwAccess == "ro" } { set hwAccess "r"}
    if { $hwAccess == "wo" } { set hwAccess "w"}

    if { $type == "mem" } {
			puts $RdlFile  "  external mem {"
			puts $RdlFile  "    mementries = $size ;"
			puts $RdlFile  "    memwidth   = $width ;"
			puts $RdlFile  "    sw         = $swAccess ;"
			puts $RdlFile  "  } $name ;"
    } else {
      puts $RdlFile  "  reg {"
      puts $RdlFile  "    field {"
      puts $RdlFile  "      sw    = $swAccess ;"
      puts $RdlFile  "      hw    = $hwAccess ;"
      puts $RdlFile  "    } data\[$width\] ;"
      puts $RdlFile  "  } $name\[$size\] ;\n"
    }

  }

  puts $RdlFile "}"

}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::parseIIFile {ParentName ModuleName BaseAddress AddressFile Variables AccessChannel} {

  set regs {}

  # variables passed as a list key value, convert to array for easier search
  array set ConfVars $Variables

  set addrFile [ open [file normalize $AddressFile] r]

  # pars line by line
  while { [gets $addrFile line] >= 0 } {
    # set proper bar based on variable name
    # set match [regexp {VIIItemDeclList.*Bar(\d+)} $line match bar]
    # address for DMA description is in bytes: set bytes 1
    set bytes 4

    # search for II items
    set match [regexp {^\s*VII_(AREA|WORD|BITS)} $line]
    if {1 == $match} {
      set reg     [split $line ","]
      set type    [string trim [lindex $reg 0]]
      set name    [string trim [lindex $reg 1]]
      set width   [string trim [lindex $reg 2]]
      set size    [string trim [lindex $reg 3]]
      set address [string trim [lindex $reg 6]]
      set signed  [string trim [lindex $reg 7]]
      set swAccess  [string trim [lindex $reg 4]]
      set hwAccess  [string trim [lindex $reg 5]]
      if {1 == [string match "VII_UNSIGNED*" $signed]} {
        set signed 0
      } else {
        set signed 1
      }

      if {1 == [string match "VII_WACCESS*" $swAccess]} {
        set swAccess "rw"
      } elseif {1 == [string match "VII_WNOACCESS*" $swAccess]} {
        set swAccess "ro"
      } elseif {1 == [string match "VII_RNOACCESS*" $swAccess]} {
        set swAccess "wo"
      } else {
        set swAccess "rw"
      }

      if {1 == [string match "VII_REXTERNAL*" $hwAccess] &&  $swAccess == "ro" } {
        set hwAccess "wo"
      } elseif {1 == [string match "VII_RINTERNAL*" $hwAccess]} {
        set hwAccess "ro"
      } elseif {1 == [string match "VII_REXTERNAL*" $hwAccess]} {
        set hwAccess "rw"
      } else {
        set hwAccess "rw"
      }

      if { $type == "VII_AREA" } { set type "mem"  } else { set type "reg" }

      set fracmatch [regexp {[-]{4}fracbits([-]*[a-zA-Z0-9_\*/\+]+)} $line -> fracbits]
      if {0 == $fracmatch} {
        set fracbits 0
      } else {
        set fraclist [split $fracbits "*/+"]
        foreach fracel $fraclist {
          if {0 == [regexp {^[-]*\d+$} $fracel]} {
            if {![info exists ConfVars($fracel)]} { puts "\n#ERROR: Cannot find $fracbits fracbits: $fracel variable for $name. Check config provided." ; exit -2;}
            regsub $fracel $fracbits $ConfVars($fracel) fracbits
          }
        }
        set fracbits [expr ($fracbits)]
      }

      # set width
      set widthlist [split $width "*/+-"]
      foreach widthel $widthlist {
        if {0 == [regexp {^\d+$} $widthel]} {
          if {![info exists ConfVars($widthel)]} { puts "\n#ERROR: Cannot find width: $widthel variable for $name. Check config provided." ; exit -2;}
          regsub $widthel $width $ConfVars($widthel) width
        }
      }
      set width [expr ($width)]

      # recalculate address
      set addlist [split $address "*/+-"]
      foreach addel $addlist {
        if {0 == [regexp {^\d+$} $addel]} {
          if {![info exists ConfVars($addel)]} { puts "\n#ERROR: Cannot find address: $addel variable for $name. Check config provided." ; exit -2;}
          regsub $addel $address $ConfVars($addel) address
        }
      }
      set address [expr  ($address) * $bytes + $BaseAddress]

      # recalculate realsize
      set sizelist [split $size "*/+-"]
      foreach sizeel $sizelist {
        if {0 == [regexp {^\d+$} $sizeel]} {
          if {![info exists ConfVars($sizeel)]} { puts "\n#ERROR: Cannot find $widthel variable for $name. Check config provided." ; exit -2;}
          regsub $sizeel $size $ConfVars($sizeel) size
        }
      }
      set realsize [expr ($size)*$bytes]
      # workaround for DMA constants
      # set size [expr $size / $sizediv]
      if { $size == 0 } { set size 1}
      set spaces [expr {50-[string length $name]}]
      #set cnt $modulecount($prefix)
      set reg [concat ${type} ${ParentName} ${ModuleName} ${name} ${size} ${address} ${realsize} ${width} ${fracbits} ${signed} ${swAccess} ${hwAccess}]
      lappend regs $reg
    }
  }
  close $addrFile

  return $regs
}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genMapFromIPX {ParentName ModuleName BaseAddress IPComponent Variables AccessChannel MapFile args} {

  set UseParent [lindex $args 0]
  set Separator [lindex $args 1]

  # variables passed as a list key value, convert to array for easier search
  array set ConfVars $Variables

  set fracbits 0
  set signed 0
  set width 32

  if {![namespace exists ::ipx] } {
    puts "# WARNING: Not in Vivado: cannot generate address space for $IPComponent "
    return -1
  }

  if { [file exists $IPComponent] } {
    puts "Found IP ${IPComponent} file, using as IPX file"
    ipx::open_ipxact_file $IPComponent
  } else {
    set componentXml [::fwfwk::utils::findFiles $::fwfwk::PrjPath ${IPComponent}.xml]
    if { [file exists $componentXml] } {
      puts "Found IP ${IPComponent}.xml file, using as IPX file"
      ipx::open_ipxact_file $componentXml
    } else {
      puts "ERROR: Cannot find IP xml file: $IPComponent "
      return -1
    }
  }

  set regs [ipx::get_registers -of_object [ipx::get_address_blocks * -of_objects [ipx::get_memory_maps * -of_objects [ipx::current_core]]]]

  foreach reg $regs {
    #report_property -all $reg
    set name [get_property NAME $reg]
    set regAddr [get_property ADDRESS_OFFSET $reg]
    set regAcc  [get_property ACCESS $reg]
    set regSize [get_property SIZE $reg]

    set address [expr {$regAddr + $BaseAddress}]
    set size    $regSize
    set realsize  [expr  {4 * $regSize}]

    switch $regAcc {
      "read-only" {
        set rwAccess RO
      }
      "read-write" {
        set rwAccess RW
      }
      "write-only" {
        set rwAccess WO
      }
      default {
        set rwAccess RW
      }
    }

    if { $UseParent == 0  } {
      set putline "${ModuleName}${Separator}${name}"
    } else {
      set putline "${ParentName}${Separator}${ModuleName}${Separator}${name}"
    }

    set  putline [format "%-*s %*s %*s %*s %*s %*s %*s %*s %*s" 60 ${putline} 10 ${size} 12 ${address} 12 ${realsize} 6 ${AccessChannel} 6 ${width} 6 ${fracbits} 4 ${signed} 4 ${rwAccess}]
    puts $MapFile $putline

  }
  #  ipx::open_ipxact_file [get_property XML_FILE_NAME [get_ipdefs $ipDef]]
  #  puts [ipx::get_registers -of_object [ipx::get_address_blocks * -of_objects [ipx::get_memory_maps * -of_objects [ipx::open_core $componentXml]]]]
  ipx::unload_core
  # pars line by line

}

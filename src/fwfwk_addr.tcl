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

  # foreach {key value} [array get ::fwfwk::AddressSpace] {
  #   puts "$key:$value"
  # }

  # iterate over tree
  ::fwfwk::setAddressSpace ::fwfwk

  # generate address tree
  ::fwfwk::addr::genAddrTree

  set AddrType  [lindex $args 0]
  set Separator [lindex $args 1]

  # select output file, next use in-out converter
  switch $AddrType {
    map {
      if {![file exists $::fwfwk::ProjectPath/out]} { file mkdir $::fwfwk::ProjectPath/out }
      if {![file exists $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}]} { file mkdir $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName} }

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

        switch $::fwfwk::AddressSpace($idx,Type) {
          IBUS {
            ::fwfwk::addr::genMapFromIIFile \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $mappfilemapp 0 $Separator
            ::fwfwk::addr::genMapFromIIFile \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $mappfilemapt 1 $Separator
          }
          IPX {
            ::fwfwk::addr::genMapFromIPX \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $mappfilemapp 0 $Separator
            ::fwfwk::addr::genMapFromIPX \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,Arg) \
              $::fwfwk::AddressSpace($idx,Variables) \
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
      set ParentName "$NewParentName$Separator$ParentName"
      puts "$ParentID - $idx: $NewParentName , $ParentName"
      return $ParentName
    } else {
      #set ParentName "$CurrName$Separator$ParentName"
      return $ParentName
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
      set curAddrDepth [expr {22-$curDepth}]
      #puts "$::fwfwk::AddressSpace($curId,Parent) -> $::fwfwk::AddressSpace($curId,Depth) -> $curId [lindex $ele 1]"
      puts [format "%*s- %-*s %*s" ${curDepth} "+"  24 ${curName} ${curAddrDepth} ${curAddr}]
    }
  }
  puts "----------------------------------------------------"
}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genMapFromIIFile {ParentName ModuleName BaseAddress AddressFile Variables MapFile args} {

  set UseParent [lindex $args 0]
  set Separator [lindex $args 1]

  # variables passed as a list key value, convert to array for easier search
  array set ConfVars $Variables

  #initial BAR based on the address space:
  set bar [expr {$BaseAddress >> 28}]
  set BaseAddress [expr {$BaseAddress & 0x0FFFFFFF}]

  set addrchannel [ open [file normalize $AddressFile] r]
  # pars line by line
  while { [gets $addrchannel line] >= 0 } {
    # set proper bar based on variable name
    set match [regexp {VIIItemDeclList.*Bar(\d+)} $line match bar]
    # addres for DMA description is in bytes
    if { $bar == 13 } {
      set bytes 1
      set sizediv 4
    } else {
      set bytes 4
      set sizediv 1
    }
    # search for II items
    set match [regexp {^\s*VII_(AREA|WORD|BITS)} $line]
    if {1 == $match} {
      set reg     [split $line ","]
      set name    [string trim [lindex $reg 1]]
      set width   [string trim [lindex $reg 2]]
      set size    [string trim [lindex $reg 3]]
      set address [string trim [lindex $reg 6]]
      set signed  [string trim [lindex $reg 7]]
      set rwAccess  [string trim [lindex $reg 4]]
      if {1 == [string match "VII_UNSIGNED*" $signed]} {
        set signed 0
      } else {
        set signed 1
      }

      if {1 == [string match "VII_WACCESS*" $rwAccess]} {
        set rwAccess "RW"
      } elseif {1 == [string match "VII_WNOACCESS*" $rwAccess]} {
        set rwAccess "RO"
      } elseif {1 == [string match "VII_RNOACCESS*" $rwAccess]} {
        set rwAccess "WO"
      } else {
        set rwAccess "ERROR"
      }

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
      set size [expr $size / $sizediv]
      if { $size == 0 } { set size 1}
      set spaces [expr {50-[string length $name]}]
      #set cnt $modulecount($prefix)

      if { $UseParent == 0  } {
        set putline "${ModuleName}${Separator}${name}"
      } else {
        set putline "${ParentName}${Separator}${ModuleName}${Separator}${name}"
      }
      set  putline [format "%-*s %*s %*s %*s %*s %*s %*s %*s %*s" 60 ${putline} 10 ${size} 12 ${address} 12 ${realsize} 6 ${bar} 6 ${width} 6 ${fracbits} 4 ${signed} 4 ${rwAccess}]
      puts $MapFile $putline

    }
  }

  close $addrchannel
}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genMapFromIPX {ParentName ModuleName BaseAddress ComponentName Variables MapFile args} {

  set UseParent [lindex $args 0]
  set Separator [lindex $args 1]

  # variables passed as a list key value, convert to array for easier search
  array set ConfVars $Variables

  #initial BAR based on the address space:
  set bar [expr {$BaseAddress >> 28}]
  set BaseAddress [expr {$BaseAddress & 0x0FFFFFFF}]

  set fracbits 0
  set signed 0
  set width 32
  # check if ipx exist : if in Vivado
  # puts  [namespace exists ::ipx]
  # if {$ipx::open_core} { puts "% In Vivado"}

  if {![namespace exists ::ipx] } {
    puts "# WARNING: Not in Vivado: cannot generate address space for $ComponentName "
    return
  }

  # # set ipDef [get_property IPDEF $ComponentName]
  # # puts "IP: $ipCore XML: [get_property XML_FILE_NAME [get_ipdefs $ipDef]]"
  # # get_files -of_object [get_ips $ipCore]

  puts [get_ips $ComponentName]
  set IPfiles [join [get_files -of_objects  [get_ips $ComponentName]] \n]
  # set dir [get_property IP_DIR [get_ips $ComponentName]]
  set componentXml [file dirname [lindex $IPfiles [lsearch -regexp $IPfiles $ComponentName.*.xdc]]]/$ComponentName.xml
  ipx::open_ipxact_file $componentXml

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

    set  putline [format "%-*s %*s %*s %*s %*s %*s %*s %*s %*s" 60 ${putline} 10 ${size} 12 ${address} 12 ${realsize} 6 ${bar} 6 ${width} 6 ${fracbits} 4 ${signed} 4 ${rwAccess}]
    puts $MapFile $putline

  }
  #  ipx::open_ipxact_file [get_property XML_FILE_NAME [get_ipdefs $ipDef]]
  #  puts [ipx::get_registers -of_object [ipx::get_address_blocks * -of_objects [ipx::get_memory_maps * -of_objects [ipx::open_core $componentXml]]]]
  ipx::unload_core
  # pars line by line

}

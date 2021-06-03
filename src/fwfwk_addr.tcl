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

  ::fwfwk::addAddressSpace ::fwfwk ::fwfwk::AddressSpace $::fwfwk::ProjectName PROJECT  0 ""

  # iterate over tree
  ::fwfwk::setAddressSpace ::fwfwk

  # select output file, next use in-out converter
  switch $args {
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
              $::fwfwk::AddressSpace($idx,AddressFile)"\

        set ParentName [::fwfwk::addr::getParentName $idx "."]

        switch $::fwfwk::AddressSpace($idx,Type) {
          IBUS {
            ::fwfwk::addr::genMapFromIIFile \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,AddressFile) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $mappfilemapp 0 "."
            ::fwfwk::addr::genMapFromIIFile \
              $ParentName \
              $::fwfwk::AddressSpace($idx,Name) \
              $::fwfwk::AddressSpace($idx,BaseAddress) \
              $::fwfwk::AddressSpace($idx,AddressFile) \
              $::fwfwk::AddressSpace($idx,Variables) \
              $mappfilemapt 1 "."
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

  set ParentID $::fwfwk::AddressSpace($idx,Parent)
  set ParentName ""

  if { $idx > 1 } {
    set ParentName $::fwfwk::AddressSpace($ParentID,Name)${Separator}${ParentName}
  }
  # puts "Parent name: $ParentName"
  # puts "Parent id: $ParentID"
  #for {set idx $ParentID} {$idx > 1} { set idx $::fwfwk::AddressSpace($idx,Parent)} {
    # set ParentName $::fwfwk::AddressSpace($idx,Name)${Separator}${ParentName}
  #}

  return $ParentName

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

  set addrchannel [ open $AddressFile r]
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
        set putline "${ParentName}${ModuleName}${Separator}${name}"
      }
      set  putline [format "%-*s %*s %*s %*s %*s %*s %*s %*s %*s" 60 ${putline} 10 ${size} 12 ${address} 12 ${realsize} 6 ${bar} 6 ${width} 6 ${fracbits} 4 ${signed} 4 ${rwAccess}]
      puts $MapFile $putline

    }
  }

  close $addrchannel
}

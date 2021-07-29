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
      dict for {channelname nodes} $::fwfwk::AccessChannels {
        set ParentName [dict get $nodes 1 Name]

        #decode access channel
        set match [regexp {([A-D]*)([0-9]+)} $channelname val mode ch]
        if { $mode == "D" } {
          set accessChannel [expr {13 + $ch}]
        } elseif { $mode == "B" } {
          set accessChannel $ch
        } else {
          set accessChannel 0
        }

        foreach nodeId [dict keys $nodes] {

          puts "Parsing $nodeId: [dict get $nodes $nodeId Name] :\
                [dict get $nodes $nodeId Type]:\
                @[dict get $nodes $nodeId BaseAddress] :\
                [dict get $nodes $nodeId Type]"

          if {![file exists $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.desyrdl]} { file mkdir $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.desyrdl }
          if {![file exists $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.desyrdl/rdl]} { file mkdir $::fwfwk::PrjBuildPath/${::fwfwk::PrjBuildName}.desyrdl/rdl }

          set fileNameRdl [file join $::fwfwk::PrjBuildPath ${::fwfwk::PrjBuildName}.desyrdl rdl \
                             [dict get $nodes $nodeId Name].rdl]
#                           ${::fwfwk::PrjBuildName}_$::fwfwk::AddressSpace($idx,AccessChannel).rdl]
          set fileNameSV  [file join $::fwfwk::PrjBuildPath ${::fwfwk::PrjBuildName}.desyrdl rdl \
                             [dict get $nodes $nodeId Name].sv]

          switch [dict get $nodes $nodeId Type] {
            RDL {
              file copy -force [file normalize [dict get $nodes $nodeId Arg]] $fileNameRdl
              set Variables [dict get $nodes $nodeId Variables]
              if {[llength $Variables] > 0} {
                genSVFromConfig $Variables $fileNameSV
              }
            }
            IBUS {
              set rdlFileHandle [open $fileNameRdl w]
              ::fwfwk::addr::genRdlFromIIFile \
                $ParentName \
                [dict get $nodes $nodeId Name] \
                [dict get $nodes $nodeId BaseAddress] \
                [dict get $nodes $nodeId Arg] \
                [dict get $nodes $nodeId Variables] \
                $accessChannel \
                $rdlFileHandle 0 $Separator
              close $rdlFileHandle
            }
            TOP {
              set rdlFileHandle [open $fileNameRdl w]
              ::fwfwk::addr::genRdlFromParent \
                $nodes \
                $nodeId \
                $rdlFileHandle
              close $rdlFileHandle
            }
            default {puts "Node $nodeId not handled by DesyRDL"}
          }

          # add .rdl file to a dict, one dict per access channel.
          # key: nodeId, value: filename
          dict set ::fwfwk::RdlFilenames $channelname $nodeId $fileNameRdl
        }
      }
      puts "List of .rdl files in project:"
      dict for {channelname files} $::fwfwk::RdlFilenames {
        puts "  in access channel $channelname:"
        dict for {nodeId filename} $files {
          puts "    nodeId = $nodeId, filename = $filename"
        }
      }

      # DesyRDL is called for each access channel individually
      dict for {channelname files} $::fwfwk::RdlFilenames {

        set DesyRDLPath [file normalize "../../desyrdl/"]

        # initialize list with common .rdl files from desyrdl
        set RdlFilenamesPerCh [lsort [glob -nocomplain -dir $DesyRDLPath/libraries/rdl *.rdl]]

        foreach nodeId [lsort -decreasing [dict keys $files]] {
          lappend RdlFilenamesPerCh [dict get $files $nodeId]
        }

        # generate a .mapp and .mapt file
        set outPath $::fwfwk::ProjectPath/out/${::fwfwk::PrjBuildName}
        set cmdArgs "$DesyRDLPath/desyrdl/desyrdl.py -o $outPath -i $RdlFilenamesPerCh -f map"

        # Tcl treats any output on stderr as an error, so pipe it to stdout
        exec sh -c "python $cmdArgs 2>&1"

        # generate VHDL files
        set outPath [file join $::fwfwk::PrjBuildPath ${::fwfwk::PrjBuildName}.desyrdl vhdl]
        set cmdArgs "$DesyRDLPath/desyrdl/desyrdl.py -o $outPath -i $RdlFilenamesPerCh -f vhdl"
        exec sh -c "python $cmdArgs 2>&1"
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
  # make sure each node has an access channel
  set ::fwfwk::AddressSpace(0,AccessChannel) 0
  set ::fwfwk::AddressSpace(1,AccessChannel) 0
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
  puts "Now converting AddressSpace to a dict and splitting it by AccessChannel"
  puts "----------------------------------------------------"

  # make this a nested dict without INIT (curId==0) and PROJECT (curId==1):
  foreach ele $las {
    set curId  [lindex  $ele 0]
    set curKey [lindex  $ele 1]
    set curVal [lindex  $ele 2]
    # create a nested dict
    # the key-value pair is curId and [dict create $curKey $curVal]
    if [expr $curId > 1] {
      dict set ::fwfwk::DictAddressSpace $curId $curKey $curVal
    }
  }

  set AccessChannels {}
  dict for {id content} $::fwfwk::DictAddressSpace {
    set curParent           [dict get $content Parent]
    set curAccessChannel    [dict get $content AccessChannel]
    set AccessChannelExists [dict exists $AccessChannels $curAccessChannel]

    # If the parent was PROJECT then we shouldn't compare the access channels,
    # the node is at the top now and will get a new parent later on.
    if {$curParent == 1} {
      set AccessChannelsEqual 0
    } else {
      set parentAccessChannel [dict get $::fwfwk::DictAddressSpace $curParent AccessChannel]
      set AccessChannelsEqual [expr {$curAccessChannel eq $parentAccessChannel}]
    }

    # check if we are sane. The access channel should exist if the parent has the same one.
    if [expr {!$AccessChannelExists && $AccessChannelsEqual}] {
      puts "\n#ERROR: the parent's access channel does not exist"
      puts "At id $id, content $content"
      exit -2
    }

    # check for an empty access channel and assume the parent's one by default
    if {$curAccessChannel == {}} {
      if {[info exists $parentAccessChannel]} {
        puts "\n#WARNING: empty access channel, trying to set the parent's one"
        puts "At id $id, content $content"
        set curAccessChannel $parentAccessChannel
      } else {
        puts "\n#ERROR: a top-level node has an empty access channel"
        puts "At id $id, content $content"
        exit -2
      }
    }

    # add this node to the corresponding access channel
    dict set AccessChannels $curAccessChannel $id $content

    # if the direct parent had a different access channel, move it directly under top
    if [expr {!$AccessChannelsEqual}] {
      dict set AccessChannels $curAccessChannel $id Parent 1
    }
  }

  # give each access channel a new top
  foreach ch [dict keys $AccessChannels] {
    set NodesInChannel [dict size [dict get $AccessChannels $ch]]
    dict set AccessChannels $ch 1 Name ${ch}_top
    dict set AccessChannels $ch 1 AccessChannel ${ch}
    dict set AccessChannels $ch 1 Type TOP
    dict set AccessChannels $ch 1 BaseAddress 0
    dict set AccessChannels $ch 1 Parent 0 ; # make it easier to iterate over the dict
    dict set AccessChannels $ch 1 Arg ""
    dict set AccessChannels $ch 1 Variables ""
  }

  # the top is at the end now, so sort each channel by ID again
  dict for {ch nodes} $AccessChannels {
    foreach node [lsort [dict keys $nodes]] {
      dict set ::fwfwk::AccessChannels $ch $node [dict get $nodes $node]
    }
  }
}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genMapFromIIFile {ParentName ModuleName BaseAddress AddressFile Variables AccessChannel MapFile args} {

  set UseParent [lindex $args 0]
  set Separator [lindex $args 1]

  set regs [parseIIFile $BaseAddress $AddressFile $Variables $AccessChannel]

  foreach reg  $regs {
    set type       [lindex $reg 0]
    set name       [lindex $reg 1]
    set size       [lindex $reg 2]
    set address    [lindex $reg 3]
    set realsize   [lindex $reg 4]
    set width      [lindex $reg 5]
    set fracbits   [lindex $reg 6]
    set signed     [lindex $reg 7]
    set swAccess   [lindex $reg 8]
    set hwAccess   [lindex $reg 9]

    if { $UseParent == 0  } {
      set putline "${ModuleName}${Separator}${name}"
    } else {
      set putline "${ParentName}${Separator}${ModuleName}${Separator}${name}"
    }
    set  putline [format "%-*s %*s %*s %*s %*s %*s %*s %*s %*s" 60 ${putline} 10 ${size} 12 ${address} 12 ${realsize} 6 ${AccessChannel} 6 ${width} 6 ${fracbits} 4 ${signed} 4 ${swAccess}]
    puts $MapFile $putline
  }


}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genRdlFromParent {Nodes Idx RdlFile} {

  set ModuleName [dict get $Nodes $Idx Name]

  puts $RdlFile "\naddrmap $ModuleName {"

  dict for {id content} $Nodes {
    if {[dict get $content Parent] == $Idx} {
      puts $RdlFile "  [dict get $content Name] [dict get $content Name] @[dict get $content BaseAddress] ;"
    }
  }

  puts $RdlFile "} ;"

}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::addr::genRdlFromIIFile {ParentName ModuleName BaseAddress AddressFile Variables AccessChannel RdlFile args} {

  set UseParent [lindex $args 0]
  set Separator [lindex $args 1]

  set regs [parseIIFile $BaseAddress $AddressFile $Variables $AccessChannel]

  puts $RdlFile "addrmap $ModuleName {"

  foreach reg  $regs {
    set type       [lindex $reg 0]
    set name       [lindex $reg 1]
    set size       [lindex $reg 2]
    set address    [lindex $reg 3]
    set realsize   [lindex $reg 4]
    set width      [lindex $reg 5]
    set fracbits   [lindex $reg 6]
    set signed     [lindex $reg 7]
    set swAccess   [lindex $reg 8]
    set hwAccess   [lindex $reg 9]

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

  puts $RdlFile "} ;"

}
# ==============================================================================
# ------------------------------------------------------------------------------
# parses II  file, calculates items addresses and eval variables
proc ::fwfwk::addr::parseIIFile {BaseAddress AddressFile Variables AccessChannel} {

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

      if { $type == "VII_WORD" } { set type "reg"  } else { set type "mem" }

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
      set reg [concat ${type} ${name} ${size} ${address} ${realsize} ${width} ${fracbits} ${signed} ${swAccess} ${hwAccess}]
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
# ==============================================================================
# ------------------------------------------------------------------------------

proc ::fwfwk::addr::genSVFromConfig {Config fileName} {
  # we want to align variables in the config file below, so first
  # obtain the maximum length of a config variable name
  set maxlen 0
  dict for {key value} $Config {
    set len [string length $key]
    if {$len > $maxlen} {
      set maxlen $len
    }
  }

  set fileHandle [open [file normalize $fileName] w]
  puts "Writing configuration constants to $fileName"
  dict for {key value} $Config {
    # - for left-justified
    # * to take the width from an arg (here: $maxlen)
    # s for no conversion, just a string
    set line [format "`define %-*s %s " $maxlen $key $value]
    puts $fileHandle $line
  }
  close $fileHandle
}

## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2019-2021 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2019-12-22
# @author Lukasz Butkowski <lukasz.butkowski@desy.de>
# @author Michael Buechler <michael.buechler@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# Part of DESY FPGA Firmware Framework (fwk)
# FPGA firmware framework script handling address generation
# --------------------------------------------------------------------------- #



namespace eval ::fwk::addr {
  variable ArtifactsPath
  variable TypesToGen {vhdl map}; # by default generate all
  variable TypesToAdd {}
  variable UserLibraryDirs {}
  variable UserTemplateDir
  variable MapMergeThr 256
  variable MapMergeChs {0 1 2 3 4 5 13 14 15 16}; # Default
}

# namespace with addtess space tree proceudres
namespace eval ::fwk::addr::tree {

  # ------------------------------------------------------------
  proc init_tree {tree_} {
    upvar 1 $tree_ tree
    # intialize if tree empty,
    if {! [dict exists $tree NodeIndex]} {
      dict set tree NodeIndex -1
    }
    if {! [dict exists $tree Channels]} {
      dict set tree Channels {}
    }
    if {! [dict exists $tree Nodes]} {
      dict set tree Nodes {}
    }
  }

  # ------------------------------------------------------------
  proc generate_node_indx {tree_} {
    upvar 1 $tree_ tree
    set counter [dict get $tree NodeIndex]
    incr counter
    dict set tree NodeIndex $counter
    return "$counter"
  }

  # ------------------------------------------------------------
  proc find_node_by_name {tree name {channel 0}} {
    foreach node_id [dict keys [dict get $tree Nodes]] {
      if { [dict get $tree Nodes $node_id Channel] == $channel && \
           [dict get $tree Nodes $node_id Name] eq $name} {
        return $node_id
      }
    }
    return ""
  }

  # ------------------------------------------------------------
  proc find_node_by_id {tree id {channel 0}} {
    foreach node_id [dict keys [dict get $tree Nodes]] {
      if { [dict get $tree Nodes $node_id Channel] == $channel && \
           [dict get $tree Nodes $node_id Id] eq $id } {
        return $node_id
      }
    }
    return ""
  }

  # ------------------------------------------------------------
  proc add_node {tree_ node} {
    upvar 1 $tree_ tree
    set indx [generate_node_indx tree]
    set channel [dict get $node Channel]
    set parent_id [dict get $node Parent]
    if { $parent_id eq ""} {
      # check if root node exist for this channel
      # only one root allowed in channel
      if { [dict exists $tree Channels $channel]} {
        ::fwk::printError "Only one root node allowed per access channel.\n\
 Channel $channel has already a root node: [dict get $tree Channels $channel].\n\
 Please change Channel or Parent name for the node:\n \{$node\}\n"
        ::fwk::exit -1
      }
      dict set tree Channels $channel RootNode $indx
      set parent_indx ""
    } else {
      set parent_indx [find_node_by_id $tree $parent_id $channel]
      set channel [dict get $tree Nodes $parent_indx Channel]
    }
    dict set node Channel $channel
    dict set node ParentIndx $parent_indx
    dict set node Children {}
    dict set tree Nodes $indx $node
    return $indx
  }

  proc add_root_node {tree_ node} {
    upvar 1 $tree_ tree
    set channel [dict get $node Channel]
    if {![dict exists $tree Channels $channel]} {
      dict set chnode Type "top"
      dict set chnode Id   "ch${channel}_top"
      dict set chnode Name "ch${channel}_top"
      dict set chnode Parent ""
      dict set chnode Channel $channel
      dict set chnode Address 0
      dict set chnode Size 0xFFFFFFFFFFFFFFFF
      add_node tree $chnode
    }
    return "ch${channel}_top"
  }
  # ------------------------------------------------------------
  proc add_child {tree_ node} {
    upvar 1 $tree_ tree
    set parent_id [dict get $node Parent]
    set channel [dict get $node Channel]
    set parent_indx [find_node_by_id $tree $parent_id $channel]
    # puts $tree
    if {![dict exists $tree Nodes $parent_indx]} {
      ::fwk::printError "Parent node $parent_id ($parent_indx) does not exist in the tree channel $channel.\nNode: \{$node\}"
      ::fwk::exit -1
    }
    set child_indx [add_node tree $node]
    dict set tree Nodes $parent_indx Children $child_indx [dict get $tree Nodes $child_indx Name]
    return $child_indx
  }

  # ------------------------------------------------------------
  proc add_subtree {tree_ parent_indx subtree root_indx} {
    upvar 1 $tree_ tree
    # set parent_indx [find_node_by_id $tree $parent_id]
    if {![dict exists $tree Nodes $parent_indx]} {
      ::fwk::printError "add_subtree: Parent node ($parent_indx) does not exist in the tree."
      ::fwk::exit -1
    }
    # set subtree_local [dict get $subtree]

    proc copy_node {tree_ parent_indx subtree_ node_indx} {
      upvar 1 $tree_ tree
      upvar 1 $subtree_ subtree
      set node [dict get $subtree Nodes $node_indx]
      if {[dict get $node Type] != "top"} {
        dict set node Parent [dict get $tree Nodes $parent_indx Id]
        dict set node Channel [dict get $tree Nodes $parent_indx Channel]
        # puts [dict get $subtree Nodes $node_indx]1
        set parent_indx [add_child tree $node]
        puts "ading node $node_indx : [dict get $node Id] : [dict get $node Name] - [dict get $node Channel] to [dict get $tree Ns] [dict get $tree Nodes $parent_indx Id]"
      }
      set parent_id [dict get $tree Nodes $parent_indx Id]
      set parent_channel [dict get $tree Nodes $parent_indx Channel]
      dict for {child_indx child} [dict get $node Children] {
        # dict set subtree Nodes $child_indx Parent $parent_id
        # dict set subtree Nodes $child_indx Channel $parent_channel
        copy_node tree $parent_indx subtree $child_indx
      }
    }

    copy_node tree $parent_indx subtree $root_indx
  }

  proc print_tree_recursive {tree_ node_indx level} {
    upvar 1 $tree_ tree
    set node [dict get $tree Nodes $node_indx]
    # puts "[string repeat " " $level]+- [dict get $node Id] ([dict get $node Id]) [dict get $node Type]: [dict get $node Channel]"
    set indent [expr {$level + 3}]
    set curAddrDepth [expr {20-$level}]
    puts [format "%*s- %-*s %*s %*s %s" \
            ${indent} "+-"  \
            46 "[dict get $node Id] ([dict get $node Id])" \
            ${curAddrDepth} [dict get $node Address] \
            18 [dict get $node Size] [dict get $node Channel]]
    foreach child_id [dict keys [dict get $node Children]] {
      print_tree_recursive tree $child_id [expr {$level + 1}]
    }
  }

  proc print_tree {tree_} {
    upvar 1 $tree_ tree
    dict for {channel_id channel} [dict get $tree Channels] {
      set root_indx [dict get $channel RootNode]
      puts "Channel $channel_id"
      print_tree_recursive tree $root_indx 0
    }
  }

  namespace export init_tree
  namespace export add_node
  namespace export add_root_node
  namespace export add_child
  namespace export add_subtree
  namespace export print_tree
}

namespace eval ::fwk::addr {

  proc decodeAddress {address_data} {
    set match [regexp {([0-9]+)([GMk]+)} $address_data val num unit]
    if {$match == 1} {
      if { $unit == "k" } { set unitMul 1024 }
      if { $unit == "M" } { set unitMul 1048576 } ; # 1024*1024
      if { $unit == "G" } { set unitMul 1073741824 } ; # 1024*1024*1024
      set address_data [format "0x%08X" [expr {$num * $unitMul - 1 }] ]
    }
    return $address_data
  }
  # ------------------------------------------------------------------------------
  # allows to invoko main address space generateion
  proc ::fwk::addr::generate { {types {} } } {
    if { $types == {} } {
      ::fwk::printInfo "::fwk::addr::generate No argument provided, using TypesToGen variable"
      ::fwk::printInfo "TypesToGen: $::fwk::addr::TypesToGen"
      ::fwk::addr::main $::fwk::addr::TypesToGen
    } else {
      ::fwk::printInfo "::fwk::addr::generate Generating: $types"
      ::fwk::addr::main $types
    }
  }

  # ------------------------------------------------------------------------------
  proc main {args} {
    # decode and check arguments
    set addrType      [lindex $args 0]
    set addressSpace  [lindex $args 1]
    set projectName   [lindex $args 2]

    if { $addressSpace == "" } {
      upvar 0 ::fwk::src::AddressSpace AddressSpace
    } else {
      upvar 0 $addressSpace AddressSpace
    }
    if {$projectName==""} {set projectName $::fwk::PrjBuildName}

    # -------------------------------------------------------
    ::fwk::printInfo "Iterate over address space trees and merge"

    # constructTree AddressSpace

    ::fwk::printDivider
    ::fwk::printInfo "Constructed address space tree under ::fwk::AddressSpace"

    # package require dicttool
    ::fwk::addr::tree::print_tree AddressSpace
    # puts [dict print $AddressSpace]
    # --------------------------------------------------------
    # Artifacts
    set artifactsPath ${::fwk::PrjPath}/${projectName}/${projectName}.desyrdl
    if {![file exists $artifactsPath]} { file mkdir $artifactsPath }

    # generate RDL files - address space database
    ::fwk::addr::gen_rdl_files AddressSpace $artifactsPath


    variable ::fwk::src::DesyRdlSrc {}

    # generate output if an argument provided
    # if { $AddrType != "" } {
    #   set TypesToGen $AddrType

    #   ::fwk::addr::genAddrSrc
    # }

  return 0
  }

  # ------------------------------------------------------------------------------
  proc gen_rdl_files {tree_ artifactsPath} {
    upvar 1 $tree_ tree

    ::fwk::printDivider
    ::fwk::printInfo "Generating Rdl files:"

    set rdlFilesPath ${artifactsPath}/rdl
    if {![file exists $rdlFilesPath]} { file mkdir $rdlFilesPath }
    ::fwk::utils::cleanDir $rdlFilesPath

    dict for {channel_id channel_data} [dict get $tree Channels] {
      # direcotry per channel
      set chRdlFilePath ${rdlFilesPath}/${channel_id}
      file mkdir $chRdlFilePath

      proc gen_rdl_for_node {tree node_indx path} {
        set node [dict get $tree Nodes $node_indx]
        set nodeInstanceName [dict get $node Name]
        set nodeId [dict get $node Name]
        set filePath ${path}/${nodeInstanceName}
        set fileName "${filePath}/${nodeId}"
        file mkdir $filePath
        switch [string tolower [dict get $node Type]] {
          rdl {
            file copy -force [file normalize [dict get $node File]] $fileName
          }
          top {
            genRdlForTopNode $tree $node $rdl_file
          }
        }


      }
    }

  }

  proc genRdlForTopNode {tree node_indx rdl_file} {
    
  }
  # ------------------------------------------------------------------------------
  namespace export main
  namespace export generate
  namespace export decodeAddress
}

# proc ::fwk::addr::generate { {types {} } } {
#   if { $types == {} } {
#     ::fwk::printInfo "::fwk::addr::generate No argument provided, using TypesToGen variable"
#     ::fwk::printInfo "TypesToGen: $::fwk::addr::TypesToGen"
#     ::fwk::addr::main $::fwk::addr::TypesToGen
#   } else {
#     ::fwk::printInfo "::fwk::addr::generate Generating: $types"
#     ::fwk::addr::main $types
#   }

# }
# ==============================================================================
# ------------------------------------------------------------------------------
# proc ::fwk::addr::main {args} {
#   constructTree ::fwk::src::AddressSpace

# }
# proc ::fwk::addr::main_legacy {args} {
#   variable ArtifactsPath
#   variable TypesToGen
#   variable TypesToAdd
#   variable AddressSpace

#   variable NameSpace
#   # decode argument list
#   set AddrType      [lindex $args 0]
#   set AddressSpace  [lindex $args 1]
#   set ProjectName   [lindex $args 2]
#   if {$AddressSpace==""} {set AddressSpace ::fwk::AddressSpace}
#   if {![info exists $AddressSpace]} { ::fwk::printError "Variable does not exists: $AddressSpace"; ::fwk::exit -1}
#   if {$ProjectName==""} {set ProjectName $::fwk::PrjBuildName}

#   # clear address space before recreating it
#   array unset ::fwk::AddressSpace *
#   set ::fwk::AddressSpaceDict   {}
#   set ::fwk::AddressSpaceChDict {}
#   set ::fwk::RdlFiles {}


#   # set Artifacts Path
#   set ArtifactsPath $::fwk::PrjPath/${ProjectName}/${ProjectName}.desyrdl
#   # initialize ::fwk::AddressSpace by adding PROJECT node
#   ::fwk::addAddressSpace ::fwk ::fwk::AddressSpace $::fwk::ProjectName PROJECT 0 ""

#   set NameSpace     [namespace qualifiers ${AddressSpace}]
#   set NameSpaceTail [namespace tail ${NameSpace}]

#   # iterate over tree
#   ::fwk::setAddressSpace ${NameSpace}

#   if {"::fwk::AddressSpace" != ${AddressSpace}} {
#     if {[info exists ${AddressSpace}] && [llength [array get ${AddressSpace}]] > 0} {
#       ::fwk::addAddressSpace ::fwk ::fwk::AddressSpace $NameSpaceTail ARRAY {} ${AddressSpace}
#     } else {
#       ::fwk::printWarning "AddressSpace array empty or does not exists: ${AddressSpace}"
#     }
#   }
#   # foreach {key value} [array get ::fwk::AddressSpace] {
#   #   puts "$key:$value"
#   # }
#   # gen and print address tree
#   ::fwk::addr::genAddrTree

#   # generate address dictionaries
#   ::fwk::addr::genAddrDict

#   # --------------------------------------------------------
#   # Artifacts
#   if {![file exists $ArtifactsPath]} { file mkdir $ArtifactsPath }
#   # generate RDL files - address space database
#   ::fwk::addr::genRdlFiles

#   variable ::fwk::src::DesyRdlSrc {}

#   # generate output if an argument provided
#   if { $AddrType != "" } {
#     set TypesToGen $AddrType
#     ::fwk::addr::genAddrSrc
#   }

#   return 0
# }
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::genAddrSrc {} {
  variable ArtifactsPath
  variable TypesToGen
  variable MapMergeThr
  variable MapMergeChs

  ::fwk::addr::runDesyRdl $TypesToGen

  # process generated File by DesyRDL
  # DesyRDL generates ouput per 1 access channel - one root - merge channels if needed
  # select output file, next use in-out converter
  foreach type $TypesToGen {
    switch $type {
      map {
        ::fwk::printInfo "Mapp files output path: $::fwk::ProjectPath/out/${::fwk::PrjBuildName}"
        # ::fwk::addr::runDesyRdl map
        foreach maptype {mapp mapt} {
          set mapList {}
          set mergedFileName [file join $::fwk::ProjectPath/out/${::fwk::PrjBuildName} ${::fwk::PrjBuildName}_${::fwk::VerString}.$maptype]
          set mergedMapfile  [open $mergedFileName w]
          # Injecting the map file version in the map file itself
          puts $mergedMapfile "@MAPFILE_REVISION ${::fwk::VerString}"
          ::fwk::printInfo "Creating global $maptype file"
          # copy mapfiles per access channel
          foreach accessChannel [dict keys $::fwk::RdlFiles] {
            set tmpMapPath [file join $ArtifactsPath map]
            set fileName [file join $::fwk::ProjectPath/out/${::fwk::PrjBuildName} ${::fwk::PrjBuildName}_${::fwk::VerString}_ch${accessChannel}.$maptype]
            ::fwk::printInfo "Creating $maptype file from perspective of AccessChannel:${accessChannel}"
            set mapfile [open $fileName w]
            puts $mapfile "@MAPFILE_REVISION ${::fwk::VerString}"
            set infile [file join $tmpMapPath ch${accessChannel}.$maptype]
            set inchannel [open $infile]
            while {[gets $inchannel line] >= 0} {
              if { $line != "" } {
                puts $mapfile $line
                if { [lsearch $MapMergeChs $accessChannel] >= 0 } { # add to merge map list if channel on the list
                  lappend mapList $line
                }
              }
            };
            close $inchannel
            close $mapfile
          }
          # ----------------------------
          # remove duplicates from common list with condition, remove from sorted list using indexes
          set newMapList {}
          set mapListSort [lsort $mapList]
          set idx 0
          while { $idx < [llength $mapListSort] } {
            set currR     [lindex $mapListSort $idx]
            set currRName [lindex $currR 0]
            set currRSize [lindex $currR 3]
            set currRCh   [lindex $currR 4]
            set nextIdx   [expr {$idx+1}]
            set nextR     [lindex $mapListSort $nextIdx]
            set nextRName [lindex $nextR 0]
            set nextRSize [lindex $nextR 3]
            set nextRCh   [lindex $nextR 4]

            if { $currRName == $nextRName } { # duplicate
              # higher channel has prio if size > 512 - arbitrary number - make configurable if needed
              if { ($currRCh < $nextRCh && $currRSize > $MapMergeThr) || ($currRCh > $nextRCh && $currRSize < $MapMergeThr) } {
                # remove current
                set mapListSort [lreplace $mapListSort $idx $idx]
              } else {
                # remove next
                set mapListSort [lreplace $mapListSort $nextIdx $nextIdx]
              }
            } else {            # no more duplicates
              incr idx
            }
          }
          set mapListMeta {}
          set mapListNoMeta {}
          foreach line $mapListSort {
            set match_meta [regexp {^@} $line]
            if {$match_meta} {
              lappend mapListMeta $line
            }
            set match_reg [regexp {^[A-Za-z\.0-9_]} $line]; # filters empty lines and comments
            if {$match_reg} {
              lappend mapListNoMeta $line
            }
          }
          # put meta into map file
          foreach line $mapListMeta {
            puts $mergedMapfile $line
          }
          # after duplicates removal sort back based on address, interupt registers on top
          set mapListSort [lsort -index 4 -integer  [lsort -index 2 -integer [lsort -index 8 $mapListNoMeta]]]
          foreach line $mapListSort {
            puts $mergedMapfile $line
          }
          close $mergedMapfile
        }
      }
      vhdl {
        # ::fwk::addr::runDesyRdl vhdl
      }
      h {
        # ::fwk::addr::runDesyRdl h
        # copy h per access channel
        foreach accessChannel [dict keys $::fwk::RdlFiles] {
          set tmpHPath [file join $ArtifactsPath h]
          set fileName [file join $::fwk::ProjectPath/out/${::fwk::PrjBuildName} ${::fwk::PrjBuildName}_${::fwk::VerString}_ch${accessChannel}.h]
          set hfile [open $fileName w]
          set infile [file join $tmpHPath ch${accessChannel}.h]
          set inchannel [open $infile]
          while {[gets $inchannel line] >= 0} {
            puts $hfile $line
            if { $line == "#define __desyrdl_ch${accessChannel}__H__" } {
              puts $hfile "#define DESYRDL_CH${accessChannel}_VERSION_STRING \"${::fwk::VerString}\""
              puts $hfile "#define DESYRDL_CH${accessChannel}_VERSION [format 0x%08x ${::fwk::Ver}]"
              puts $hfile "#define DESYRDL_CH${accessChannel}_SHASUM  [format 0x%08x ${::fwk::VerShasum}]"
            }
          }
          close $inchannel
          close $hfile
        }
      }
      adoc {
        # ::fwk::addr::runDesyRdl adoc
      }
      default {
        puts  "Generate only RDL files"
        # puts "# WARNING: Not supported option ::fwk::addr::main $args"
        # ::fwk::exit -7
      }
    }
  }
}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::addAddrSrc {} {
  variable ArtifactsPath
  variable TypesToAdd
  variable NameSpace

  dict for {accessChannel nodes} $::fwk::AddressSpaceChDict {
    # if {[namespace exists ::fwk::src::desyrdlch${accessChannel}]} { namespace delete ::fwk::src::desyrdlch${accessChannel}}
    foreach typeToAdd $TypesToAdd {
      switch $typeToAdd {
        vhdl {
          ::fwk::printInfo "Adding address space $TypesToAdd files to project workspace"
          if { $::fwk::ModuleOwnLib == 1 } {
            ::fwk::addSrcModule ${NameSpace}::src desyrdlch${accessChannel} $ArtifactsPath/tcl/fwk_desyrdl_multi_lib_ch${accessChannel}.tcl
          } else {
            ::fwk::addSrcModule ${NameSpace}::src desyrdlch${accessChannel} $ArtifactsPath/tcl/fwk_desyrdl_one_lib_ch${accessChannel}.tcl
          }
        }
        cocotb {
          ::fwk::printInfo "Adding cocotb address space modules to pypath"
          variable ${NameSpace}::src::AddrmapPyPath
          lappend ${NameSpace}::src::AddrmapPyPath [list $ArtifactsPath/cocotb/ "PYTHONPATH" "" "cosimulation"]
          ::fwk::addSources ${NameSpace}::src "AddrmapPyPath"
        }
        h {
          ::fwk::printInfo "Adding generated header files into the Project Workspace AccessChannel:${accessChannel}"
          # Set the source and destination directories
          set sourceDir $::fwk::ReleasePath
          set destDir $::fwk::PrjPath/${::fwk::PrjBuildName}/include
          file mkdir $destDir
          # Get a list of all header files in the source directory
          set headerFiles [glob -nocomplain -directory $sourceDir *_ch${accessChannel}.h]
          # Iterate through the list of header files and copy each one to the destination directory
          # Here the name of each header files are changed to 'desyrdl_ch(x).h"
          foreach headerFile $headerFiles {
              file copy -force $headerFile ${destDir}/desyrdl_ch${accessChannel}.h
          }
        }
      }
    }
  }
}



# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::genRdlFiles {} {
  variable ArtifactsPath
  ::fwk::printDivider
  ::fwk::printInfo "Generating Rdl files:"
  if {![file exists $::fwk::PrjBuildPath/${::fwk::PrjBuildName}.desyrdl/rdl]} { file mkdir $::fwk::PrjBuildPath/${::fwk::PrjBuildName}.desyrdl/rdl }

  ::fwk::utils::cleanDir $::fwk::PrjBuildPath/${::fwk::PrjBuildName}.desyrdl/rdl; # clean out type

  dict for {accessChannel nodes} $::fwk::AddressSpaceChDict {
    foreach nodeId [dict keys $nodes] {

      ::fwk::printInfo "Parsing $nodeId: [dict get $nodes $nodeId Name] :\
                \[[dict get $nodes $nodeId Num]\] \
                [dict get $nodes $nodeId Type]:\
                @[dict get $nodes $nodeId BaseAddress]"

      set fileNameRdl [file join $::fwk::PrjBuildPath ${::fwk::PrjBuildName}.desyrdl rdl \
                         ch${accessChannel}_[dict get $nodes $nodeId Name].rdl]
      #                           ${::fwk::PrjBuildName}_$::fwk::AddressSpace($idx,AccessChannel).rdl]
      set fileNameVH  [file join $::fwk::PrjBuildPath ${::fwk::PrjBuildName}.desyrdl rdl \
                         [dict get $nodes $nodeId Name].vh]

      set cfgVariables [dict get $nodes $nodeId Config]
      if {[llength $cfgVariables] > 0} {
        genVHFromConfig $cfgVariables $fileNameVH
      } else { # create dummy file if no configuration provided
        set tmpFile [open $fileNameVH w]
        close $tmpFile
      }

      switch [dict get $nodes $nodeId Type] {
        RDL {
          file copy -force [file normalize [dict get $nodes $nodeId Arg]] $fileNameRdl
        }
        IBUS {
          set rdlFileHandle [open $fileNameRdl w]
          ::fwk::addr::genRdlFromIIFile \
            $accessChannel \
            $nodes \
            $nodeId \
            $rdlFileHandle
          close $rdlFileHandle
        }
        TOP {
          set rdlFileHandle [open $fileNameRdl w]
          ::fwk::addr::genRdlFromParent \
            $accessChannel \
            $nodes \
            $nodeId \
            $rdlFileHandle \
            false
          close $rdlFileHandle
        }
        NODE {
          set rdlFileHandle [open $fileNameRdl w]
          ::fwk::addr::genRdlNode \
            $accessChannel \
            $nodes \
            $nodeId \
            $rdlFileHandle \
            false
          close $rdlFileHandle
        }
        IPX {
          set rdlFileHandle [open $fileNameRdl w]
          ::fwk::addr::genRdlFromIPX \
            $accessChannel \
            $nodes \
            $nodeId \
            $rdlFileHandle \
            false
          close $rdlFileHandle
        }
        INTERCONNECT {
          set rdlFileHandle [open $fileNameRdl w]
          ::fwk::addr::genRdlFromParent \
            $accessChannel \
            $nodes \
            $nodeId \
            $rdlFileHandle \
            true
          close $rdlFileHandle
        }
        default {::fwk::printError "Node $nodeId not handled by DesyRDL"; ::fwk::exit -2;}
      }

      # add .rdl file to a dict, one dict per access channel.
      # key: nodeId, value: filename
      dict set ::fwk::RdlFiles $accessChannel $nodeId $fileNameRdl
    }
  }
  ::fwk::printInfo "List of .rdl files in project:"
  dict for {accessChannel files} $::fwk::RdlFiles {
    ::fwk::printInfo "Access Channel $accessChannel:"
    dict for {nodeId filename} $files {
      set filename [string replace $filename 0 [expr {[string length ${::fwk::ProjectPath}/]-1}]]
      ::fwk::printInfo "\tnodeId = $nodeId, parent = [dict get $::fwk::AddressSpaceChDict $accessChannel $nodeId Parent], filename = $filename"
    }
  }
}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::genRdlNode {AccessChannel Nodes Idx RdlFile GenHdl} {
  # generates empty node with just a memory entry
  set ModuleName [dict get $Nodes $Idx Name]

  set words [expr {([dict get $Nodes $Idx AddressRange] + 1) / 4}]
  puts $RdlFile "\naddrmap $ModuleName \{"
  puts $RdlFile "  desyrdl_generate_hdl = false ;"
  puts $RdlFile "  desyrdl_access_channel = $AccessChannel ;"

  puts $RdlFile  "  external mem \{"
  puts $RdlFile  "    mementries        = $words ;"
  puts $RdlFile  "    memwidth          = 32 ;"
  puts $RdlFile  "  \} $ModuleName;"

  puts $RdlFile "\} ;"

}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::genRdlFromParent {AccessChannel Nodes Idx RdlFile GenHdl} {

  set ModuleName [dict get $Nodes $Idx Name]
  # count items under root parent channel,
  # use bridge only if > 1
  set NodesUnderParent 0
  dict for {id content} $Nodes {
    if {[dict get $content Parent] == $Idx} {
      set NodesUnderParent [expr {$NodesUnderParent+1}]
    }
  }

  puts $RdlFile "\naddrmap $ModuleName \{"
  puts $RdlFile "  desyrdl_generate_hdl = $GenHdl ;"
  puts $RdlFile "  desyrdl_access_channel = $AccessChannel ;"
  puts $RdlFile "  desyrdl_interface = \"AXI4L\" ;"
  if {$NodesUnderParent > 1 && $Idx == 1 } {
    puts $RdlFile "  bridge;"
  }
  # TODO add a configuration value or so for the interface

  dict for {id content} $Nodes {
    if {[dict get $content Parent] == $Idx} {
      set properties ""
      # set Config [dict get $content Config]
      # if { $Config != ""} {
      #   foreach {prop val} $Config {
      #     if { ![string is double -strict $val]} { set val "\"$val\""}; # put non numbers in double quote
      #     if { $properties == ""} { set properties ".${prop}($val)"
      #     } else { set properties "$properties,.${prop}($val)" }
      #   }
      #   set properties "#($properties)"
      # }

      set num [dict get $content Num]
      set identifier [dict get $content Id]

      # Instances within the generated RDL must be relative to the parent.
      set ParentAddress [dict get $::fwk::AddressSpaceChDict $AccessChannel $Idx BaseAddress]
      set RelAddress [expr {[dict get $content BaseAddress] - $ParentAddress}]
      set stride [expr {[dict get $content AddressRange] + 1}]

      if { $num == "" } {
        puts $RdlFile "  [dict get $content Name] $properties $identifier @$RelAddress;"
        # puts $RdlFile "  external mem {} channel_high_address @$stride;"

      } else {
        puts $RdlFile "  [dict get $content Name] $properties $identifier \[$num\] @$RelAddress += $stride;"
      }
      #if { $NodesUnderParent > 1 && $Idx == 1 } {

      #}
    }
  }

  puts $RdlFile "\} ;"

}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::genRdlFromIIFile {AccessChannel Nodes Idx RdlFile} {
  set ModuleName  [dict get $Nodes $Idx Name]
  set BaseAddress [dict get $Nodes $Idx BaseAddress]
  set AddressFile [dict get $Nodes $Idx Arg]
  set Config   [dict get $Nodes $Idx Config]

  set regs [parseIIFile $BaseAddress $AddressFile $Config $AccessChannel]

  puts $RdlFile "addrmap $ModuleName \{"
  puts $RdlFile "  desyrdl_generate_hdl = false ;"
  puts $RdlFile "  desyrdl_access_channel = $AccessChannel ;"
  puts $RdlFile "  desyrdl_interface  = \"IBUS\" ;"

  # find nodes with this node as parent, instantiate them
  dict for {id content} $Nodes {
    # Instances within the generated RDL must be relative to the parent.
    set ParentAddress [dict get $::fwk::AddressSpaceChDict $AccessChannel $Idx BaseAddress]
    set RelAddress [expr {[dict get $content BaseAddress] - $ParentAddress}]

    if {[dict get $content Parent] == $Idx} {
      set num [dict get $content Num]
      set identifier [dict get $content Id]
      if { $num == "" } {
        puts $RdlFile "  [dict get $content Name] $identifier @${RelAddress};"
      } else {
        set stride [expr {[dict get $content AddressRange] + 1}]
        puts $RdlFile "  [dict get $content Name] $identifier \[$num\] @${RelAddress} += $stride;"
      }
    }
  }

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

    if { ($hwAccess == "w" || $hwAccess == "rw") && ($swAccess == "w" || $swAccess == "rw")} {
      set we "true"
    } else { set we "false" }
    # decode data type to [u]<int|(fixed<N>)>
    # not covered by II files: char, float, double, half
    if { $fracbits > 0 } {
      set data_type "fixed$fracbits"
    } else {
      set data_type "int"
    }
    # pretend "u" if unsigned
    if { $signed  == 0 } { set data_type "u$data_type" }


    if { $type == "mem" } {
      puts $RdlFile  "  external mem \{"
      puts $RdlFile  "    mementries         = $size ;"
      puts $RdlFile  "    memwidth           = 32 ;"
      puts $RdlFile  "    sw                 = $swAccess ;"
      puts $RdlFile  "    desyrdl_data_type  = \"$data_type\" ;"
      puts $RdlFile  "    default desyrdl_data_type = \"$data_type\" ;"
      puts $RdlFile  "    default regwidth   = 32 ;"
      puts $RdlFile  "    default fieldwidth = $width ;"
      puts $RdlFile  "    reg \{"
      puts $RdlFile  "      desc = \"IBUS memory element\";"
      puts $RdlFile  "      field \{\} data ;"
      puts $RdlFile  "    \} DATATYPE\[$size\] ;"
      puts $RdlFile  "  \} $name @$address ;"
    } elseif { $type == "reg" } {
      puts $RdlFile  "  reg \{"
      puts $RdlFile  "    default sw        = $swAccess ;"
      puts $RdlFile  "    default hw        = $hwAccess ;"
      puts $RdlFile  "    default we        = $we ;"
      puts $RdlFile  "    desyrdl_data_type = \"$data_type\" ;"
      puts $RdlFile  "    field \{"
      puts $RdlFile  "    \} data\[$width\] ;"
      puts $RdlFile  "  \} $name\[$size\] @$address ;\n"
    } else {
      puts $RdlFile  " // external placed over tcl \"$name\[$size\] @$address \""
    }

  }

  puts $RdlFile "\} ;"

}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::runDesyRdl {outType} {
  variable ArtifactsPath
  variable TypesToAdd
  variable UserLibraryDirs
  variable UserTemplateDir

  set outPath [file join $ArtifactsPath]
  file mkdir $outPath
  ::fwk::utils::cleanDir $outPath/$outType; # clean out type
  ::fwk::printDivider
  ::fwk::printInfo "Running DesyRdl to generate $outType files: "
  # variable ::fwk::src::DesyRdlSrc {}

  # run DesyRDL separately for each access channel
  dict for {accessChannel files} $::fwk::RdlFiles {

    set RdlFilenamesPerCh {}
    foreach nodeId [lsort -integer -decreasing [dict keys $files]] {
      set rdlFile [dict get $files $nodeId]
      # append to the list only if file does not exist
      if { [lsearch $RdlFilenamesPerCh $rdlFile] == -1 } {
        lappend RdlFilenamesPerCh $rdlFile
      }
    }

    # The Tcl interpreter might set these environment variables, causing
    # problems when running our own Python program below. A specific example is
    # Vivado <2020.2 which bundles Python 2.7 while Vivado 2020.2 bundles
    # Python 3.8.
    array set orig_env [array get ::env "PYTHON*"]
    array unset ::env "PYTHON*"

    set cmdToRun "desyrdl -o $outPath -i $RdlFilenamesPerCh -f $outType tcl"
    if [llength ${::fwk::addr::UserLibraryDirs}] {
      set cmdToRun "$cmdToRun -l"
      foreach userLibDir ${::fwk::addr::UserLibraryDirs} {
        set cmdToRun "$cmdToRun $userLibDir"
      }
    }
    if [info exists UserTemplateDir] {
      set cmdToRun "$cmdToRun -t $UserTemplateDir"
    }

    # puts [exec bash -c $cmdToRun]
    # -----------------------------------------------------------------------------
    if { [catch { eval exec >&@stdout "$cmdToRun" } resulttext] } {
      ::fwk::printError "DesyRdl failed:"
      ::fwk::exit -2
    }

    set fp [open $ArtifactsPath/desyrdl.log "w"]
    puts $fp $resulttext
    close $fp

    array set ::env [array get orig_env]
  }
  ::fwk::printDivider
}

# ==============================================================================
# ------------------------------------------------------------------------------
# parses II  file, calculates items addresses and eval variables
proc ::fwk::addr::parseIIFile {BaseAddress AddressFile Config AccessChannel} {

  set regs {}

  # variables passed as a list key value, convert to array for easier search
  array set ConfVars $Config

  set addrFile [ open [file normalize $AddressFile] r]

  # pars line by line
  while { [gets $addrFile line] >= 0 } {
    # set proper bar based on variable name
    # set match [regexp {VIIItemDeclList.*Bar(\d+)} $line match bar]
    # address for DMA description is in bytes: set bytes 1
    set bytes 4

    # search for II items
    set match [regexp {^\s*VII_(AREA|EXTB|WORD|BITS)} $line]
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

      if { $type == "VII_WORD" } {
        set type "reg"
      } elseif { $type == "VII_EXTB" } {
        set type "ext"
      } else { set type "mem" }

      set fracmatch [regexp {[-]{4}fracbits([-]*[a-zA-Z0-9_\*/\+]+)} $line -> fracbits]
      if {0 == $fracmatch} {
        set fracbits 0
      } else {
        set fraclist [split $fracbits "*/+"]
        foreach fracel $fraclist {
          if {0 == [regexp {^[-]*\d+$} $fracel]} {
            if {![info exists ConfVars($fracel)]} { puts "\n#ERROR: Cannot find $fracbits fracbits: $fracel variable for $name. Check config provided." ; ::fwk::exit -2;}
            regsub $fracel $fracbits $ConfVars($fracel) fracbits
          }
        }
        set fracbits [expr ($fracbits)]
      }

      # set width
      set widthlist [split $width "*/+-"]
      foreach widthel $widthlist {
        if {0 == [regexp {^\d+$} $widthel]} {
          if {![info exists ConfVars($widthel)]} { puts "\n#ERROR: Cannot find width: $widthel variable for $name. Check config provided." ; ::fwk::exit -2;}
          regsub $widthel $width $ConfVars($widthel) width
        }
      }
      set width [expr ($width)]

      # recalculate address
      set addlist [split $address "*/+-"]
      foreach addel $addlist {
        if {0 == [regexp {^\d+$} $addel]} {
          if {![info exists ConfVars($addel)]} { puts "\n#ERROR: Cannot find address: $addel variable for $name. Check config provided." ; ::fwk::exit -2;}
          regsub $addel $address $ConfVars($addel) address
        }
      }
      set address [expr  ($address) * $bytes]

      # recalculate realsize
      set sizelist [split $size "*/+-"]
      foreach sizeel $sizelist {
        if {0 == [regexp {^\d+$} $sizeel]} {
          if {![info exists ConfVars($sizeel)]} { puts "\n#ERROR: Cannot find $widthel variable for $name. Check config provided." ; ::fwk::exit -2;}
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
proc ::fwk::addr::genRdlFromIPX {AccessChannel Nodes Idx RdlFile GenHdl} {
    # generates empty node with just a memory entry
    set ModuleName  [dict get $Nodes $Idx Name]
    set BaseAddress [dict get $Nodes $Idx BaseAddress]
    set IPComponent [dict get $Nodes $Idx Arg]
    set Config   [dict get $Nodes $Idx Config]
    set AddressRange [dict get $Nodes $Idx AddressRange]

    puts $RdlFile "\naddrmap $ModuleName \{"
    puts $RdlFile "  desyrdl_generate_hdl = false ;"
    puts $RdlFile "  desyrdl_access_channel = $AccessChannel ;"
    puts $RdlFile "  desyrdl_interface = \"AXI4L\" ;"

     if {![namespace exists ::ipx] } {
       ::fwk::printWarning "Not in Vivado: cannot generate address space for $IPComponent. Placing generig MEM regin in $IPComponent."
       puts $RdlFile  "  external mem \{"
       puts $RdlFile  "    mementries        = [expr {($AddressRange + 1) / 4}] ;"
       puts $RdlFile  "    memwidth          = 32 ;"
       puts $RdlFile  "  \} MEM ;"
       puts $RdlFile "\} ;"
       return -1
     }

    if { [file exists $IPComponent] } {
      puts "Found IP ${IPComponent} file, using as IPX file"
      ipx::open_ipxact_file $IPComponent
    } else {
      set componentXml [::fwk::utils::findFiles $::fwk::PrjBuildPath ${IPComponent}.xml]
      if { [llength $componentXml] > 1 } { # pick fist on list if found multiple xmls
        ::fwk::printWarning "Found multiple IP xml files. $componentXml. Using first from the list."
        set componentXml [lindex $componentXml 0]
      }
      if { [file exists $componentXml] } {
        ::fwk::printInfo "IP: found ${IPComponent}.xml, using as IPX file: ${componentXml}"
        ipx::open_ipxact_file $componentXml
      } else {
        ::fwk::printWarning "Cannot find IP xml file: $IPComponent. Placing generig MEM region in $IPComponent."
        puts $RdlFile  "  external mem \{"
        puts $RdlFile  "    mementries        = [expr {($AddressRange + 1) / 4}] ;"
        puts $RdlFile  "    memwidth          = 32 ;"
        puts $RdlFile  "  \} MEM ;"
        puts $RdlFile "\} ;"
        return
      }
    }

    set regs [ipx::get_registers -of_object [ipx::get_address_blocks * -of_objects [lindex [ipx::get_memory_maps * -of_objects [ipx::current_core]] 0]]]
    set regsNum [llength $regs]
    if { $regsNum == 0 } {
      ::fwk::printWarning "IP $IPComponent has no registers. Placing generig MEM region based on Tcl entry."
      puts $RdlFile  "  external mem \{"
      puts $RdlFile  "    mementries        = [expr {($AddressRange + 1) / 4}] ;"
      puts $RdlFile  "    memwidth          = 32 ;"
      puts $RdlFile  "  \} MEM ;"
      puts $RdlFile "\} ;"
      return
    } else {
      ::fwk::printInfo "Found $regsNum registers in ${IPComponent}.xml"
    }

    foreach reg $regs {
      #report_property -all $reg
      set regName [get_property NAME $reg]
      set regDesc [get_property DESCRIPTION $reg]
      set regDispName [get_property DISPLAY_NAME $reg]
      set regAddr [get_property ADDRESS_OFFSET $reg]
      set regAcc  [get_property ACCESS $reg]
      set regSize [get_property SIZE $reg]
      set name [string toupper $regName]
      # replace all strange chars to _
      regsub -all {\s+|[-+,.;%$#@!()\[\]]+} $name "_" name

      switch $regAcc {
        "read-only" {
          set rwAccess r
        }
        "read-write" {
          set rwAccess rw
        }
        "write-only" {
          set rwAccess w
        }
        default {
          set rwAccess rw
        }
      }

      puts $RdlFile  "  reg \{"
      puts $RdlFile  "    name = \"$regDispName\" ;"
      puts $RdlFile  "    desc = \"$regDesc\" ;"
      puts $RdlFile  "    default sw = $rwAccess ;"
      puts $RdlFile  "    default hw = r ;"
      puts $RdlFile  "    field \{"
      puts $RdlFile  "    \} data\[$regSize\] ;"
      puts $RdlFile  "  \} $name @$regAddr ;\n"
  }

  #  ipx::open_ipxact_file [get_property XML_FILE_NAME [get_ipdefs $ipDef]]
  #  puts [ipx::get_registers -of_object [ipx::get_address_blocks * -of_objects [ipx::get_memory_maps * -of_objects [ipx::open_core $componentXml]]]]
  ipx::unload_core
  # pars line by line
  puts $RdlFile "\} ;"

}
# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::genMapFromIPX {ParentName ModuleName BaseAddress IPComponent Config AccessChannel MapFile args} {

  set UseParent [lindex $args 0]
  set Separator [lindex $args 1]

  # variables passed as a list key value, convert to array for easier search
  array set ConfVars $Config

  set fracbits 0
  set signed 0
  set width 32

  if {![namespace exists ::ipx] } {
    ::fwk::printWarning "Not in Vivado: cannot generate address space for $IPComponent "
    return -1
  }

  if { [file exists $IPComponent] } {
    puts "Found IP ${IPComponent} file, using as IPX file"
    ipx::open_ipxact_file $IPComponent
  } else {
    set componentXml [::fwk::utils::findFiles $::fwk::PrjPath ${IPComponent}.xml]
    if { [file exists $componentXml] } {
      puts "Found IP ${IPComponent}.xml file, using as IPX file"
      ipx::open_ipxact_file $componentXml
    } else {
      ::fwk::printError "Cannot find IP xml file: $IPComponent "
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
proc ::fwk::addr::genVHFromConfig {Config fileName} {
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
  ::fwk::printInfo "Writing configuration constants to $fileName"
  dict for {key value} $Config {
    # - for left-justified
    # * to take the width from an arg (here: $maxlen)
    # s for no conversion, just a string
    set match [regexp {^D_.*} $key totalmatch]
    if {![string is double -strict $value] && $match==0} { set value "\"$value\""}; # put stings in double quote
    set line [format "`define %-*s %s" $maxlen $key $value]
    puts $fileHandle $line
  }
  close $fileHandle
}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwk::addr::decodeAccessChannel {channelname} {
  set mode ""
  set match [regexp {([A-D]*)([0-9]+)} $channelname val mode ch]
#  set match [regexp {([A-D]*)([0-9]+)} $::fwk::AddressSpace($idx,AccessChannel) val mode ch]
  if { $mode == "D" } {
    set accessChannel [expr {13 + $ch}]
  } elseif { $mode != "" } {
    set accessChannel $ch
  } else {
    set accessChannel 0
  }

  return $accessChannel
}

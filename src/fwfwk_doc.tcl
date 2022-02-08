## -------------------------------------------------------------------------- #
#           ____  _____________  __                                           #
#          / __ \/ ____/ ___/\ \/ /                 _   _   _                 #
#         / / / / __/  \__ \  \  /                 / \ / \ / \                #
#        / /_/ / /___ ___/ /  / /               = ( M | S | K )=              #
#       /_____/_____//____/  /_/                   \_/ \_/ \_/                #
#                                                                             #
# --------------------------------------------------------------------------- #
# @copyright Copyright 2022 DESY
# SPDX-License-Identifier: Apache-2.0
# --------------------------------------------------------------------------- #
# @date 2022-01-09
# @author Lukasz Butkowski <lukasz.butkowski@desy.de>
# --------------------------------------------------------------------------- #
# @brief
# Part of DESY FPGA Firmware Framework (fwk)
# FPGA firmware framework script handling documentation generation
# --------------------------------------------------------------------------- #

namespace eval ::fwfwk::doc {
}

# ==============================================================================
# -----------------------------------,.-------------------------------------------
proc ::fwfwk::doc::main {{args {}}} {
  ::fwfwk::doc::pdf
}

# ==============================================================================
# ------------------------------------------------------------------------------
proc ::fwfwk::doc::pdf {args} {
  puts "\nGenerating PDF using asciidoctor-pdf:\n>>>"
  puts "file://${::fwfwk::ProjectPath}/out/${::fwfwk::ProjectName}_${::fwfwk::ProjectConf}.pdf\n<<<"
  set mainAdocFile ${::fwfwk::ProjectPath}/doc/main.adoc
  set cmdToRun \
    [list \
       asciidoctor-pdf \
       -a pdf-themesdir=${::fwfwk::ProjectPath}/fwk/tpl/doc \
       -a pdf-theme=fwk \
       -o ${::fwfwk::ProjectPath}/out/${::fwfwk::ProjectName}_${::fwfwk::ProjectConf}.pdf \
       $mainAdocFile \
       -a toc \
       -a sectnums \
       -a text-align=justify \
       -a icons=font \
       -a title-page \
       -a source-highlighter=rouge \
       -a rouge-style=base26.dark \
       -a ProjectName=${::fwfwk::ProjectName} \
       -a ProjectConf=${::fwfwk::ProjectConf} \
       -a ProjectVersion=${::fwfwk::VerString} \
       ]
  puts $cmdToRun
  puts ">>> "
  if { [catch { eval exec $cmdToRun } resulttext] } {
    puts $resulttext
  }
}

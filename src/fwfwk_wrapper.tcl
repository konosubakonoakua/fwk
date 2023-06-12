# ------------------------------------------------------------------------------
# --          ____  _____________  __                                         --
# --         / __ \/ ____/ ___/\ \/ /                 _   _   _               --
# --        / / / / __/  \__ \  \  /                 / \ / \ / \              --
# --       / /_/ / /___ ___/ /  / /               = ( M | S | K )=            --
# --      /_____/_____//____/  /_/                   \_/ \_/ \_/              --
# --                                                                          --
# ------------------------------------------------------------------------------
# --! @copyright (c) 2023 DESY
# --! SPDX-License-Identifier: Apache-2.0
# ------------------------------------------------------------------------------
# --! @date 2023-02-22
# --! @author Burak Dursun <burak.dursun@desy.de>
# ------------------------------------------------------------------------------
# --! @brief VHDL instantiation template based wrapper generation
# ------------------------------------------------------------------------------

proc generate_wrapper {template_path ip_name} {

  puts "INFO: Generating wrapper for '${ip_name}' IP..."

  # capture ports and mapping from the template
  set vho [open "${template_path}/${ip_name}.vho" r]
  set port {}
  set map {}
  set state 0
  while { [gets $vho line] >= 0 } {
    switch $state {
      1 {lappend port [string tolower $line]}
      2 {lappend map $line}
    }
    if {[string first "PORT (" $line] != -1} {set state 1} \
    elseif {[string first "PORT MAP (" $line] != -1} {set state 2} \
    elseif {[string first " );" $line] != -1} {set state 0}
  }
  close $vho

  # generate the wrapper
  set vhd [open "${template_path}/${ip_name}_wrapper.vhd" w]

  puts $vhd \
{--------------------------------------------------------------------------------
--          ____  _____________  __                                           --
--         / __ \/ ____/ ___/\ \/ /                 _   _   _                 --
--        / / / / __/  \__ \  \  /                 / \ / \ / \                --
--       / /_/ / /___ ___/ /  / /               = ( M | S | K )=              --
--      /_____/_____//____/  /_/                   \_/ \_/ \_/                --
--                                                                            --
--------------------------------------------------------------------------------
--! @copyright (c) 2023 DESY
--! SPDX-License-Identifier: CERN-OHL-W-2.0
--------------------------------------------------------------------------------}

  puts $vhd \
"--! @date 2023-02-22
--! @author Burak Dursun <burak.dursun@desy.de>
--------------------------------------------------------------------------------
--! @brief generated wrapper for ${ip_name} instance
--!
--! this file is generated using the VHDL instantiation template of generated IP
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

entity ${ip_name}_wrapper is
  port ("

  foreach line $port {puts $vhd $line}

  puts $vhd \
"end entity ${ip_name}_wrapper;

architecture generated of ${ip_name}_wrapper is

  component ${ip_name} is
    port ("

  foreach line $port {puts $vhd "  $line"}

  puts $vhd \
"  end component ${ip_name};

begin

  ins_mgt: ${ip_name}
    port map ("

  foreach line $map {puts $vhd "  $line"}

  puts $vhd \
"
end architecture generated;
"

  close $vhd
}


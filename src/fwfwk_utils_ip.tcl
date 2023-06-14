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
# --! @brief utilities for Vivado IP generation
# ------------------------------------------------------------------------------

proc ip_generate {inst ip config} {

  create_ip -name $ip -vendor xilinx.com -library ip -module_name $inst
  set_property -dict $config [get_ips $inst]
  generate_target all [get_files ${::fwfwk::PrjBuildPath}/${::fwfwk::PrjBuildName}.srcs/sources_1/ip/${inst}/${inst}.xci]
  create_ip_run [get_files ${::fwfwk::PrjBuildPath}/${::fwfwk::PrjBuildName}.srcs/sources_1/ip/${inst}/${inst}.xci]

  ::fwfwk::ip_wrapper ${::fwfwk::PrjBuildPath}/${::fwfwk::PrjBuildName}.gen/sources_1/ip/${inst} ${inst}
  return ${::fwfwk::PrjBuildPath}/${::fwfwk::PrjBuildName}.gen/sources_1/ip/${inst}/${inst}_wrapper.vhd

}

proc ip_wrapper {template_path inst} {

  puts "INFO: Generating wrapper for '${inst}' IP..."

  # capture ports and mapping from the template
  set vho [open "${template_path}/${inst}.vho" r]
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
  set vhd [open "${template_path}/${inst}_wrapper.vhd" w]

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
--! @brief generated wrapper for ${inst} instance
--!
--! this file is generated using the VHDL instantiation template of generated IP
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

entity ${inst}_wrapper is
  port ("

  foreach line $port {puts $vhd $line}

  puts $vhd \
"end entity ${inst}_wrapper;

architecture generated of ${inst}_wrapper is

  component ${inst} is
    port ("

  foreach line $port {puts $vhd "  $line"}

  puts $vhd \
"  end component ${inst};

begin

  ins_mgt: ${inst}
    port map ("

  foreach line $map {puts $vhd "  $line"}

  puts $vhd \
"
end architecture generated;
"

  close $vhd
}


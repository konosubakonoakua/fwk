------------------------------------------------------------------------------
--! SPDX-License-Identifier: Apache 2.0
------------------------------------------------------------------------------
--! @author fwk (Generated)
-------------------------------------------------------------------------------
--! @brief   template for the module version package
--! @created {DATE_STR} {TIME_STR}
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

package {PKG_NAME} is

  constant C_VERSION     : std_logic_vector(31 downto 0) := x"{VERSION}";
  constant C_TIMESTAMP   : std_logic_vector(31 downto 0) := x"{TIMESTAMP}";

end {PKG_NAME} ;


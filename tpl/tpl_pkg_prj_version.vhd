------------------------------------------------------------------------------
--! SPDX-License-Identifier: Apache 2.0
------------------------------------------------------------------------------
--! @author FWK (Generated)
-------------------------------------------------------------------------------
--! @brief   template for the project version package
--! @created {DATE_STR} {TIME_STR}
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

package {PKG_NAME} is

  constant C_PRJ_VERSION     : std_logic_vector(31 downto 0) := x"{PRJ_VERSION}" ;
  constant C_PRJ_SHASUM      : std_logic_vector(31 downto 0) := x"{PRJ_SHASUM}" ;
  constant C_PRJ_TIMESTAMP   : std_logic_vector(31 downto 0) := x"{PRJ_TIMESTAMP}" ;

end {PKG_NAME} ;


----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/02/2025 09:39:25 PM
-- Design Name: 
-- Module Name: synchronizer - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity synchronizer is
    generic (
        SYNC : integer := 2;  -- Number of synchronizer stages
        DW  : integer := 1  
    );
    port (
        clk  : in  std_logic;
        en   : in  std_logic;
        din  : in  std_logic_vector(DW-1 downto 0);
        dout : out std_logic_vector(DW-1 downto 0)
    );
end synchronizer;

architecture Behavioral of synchronizer is
    
    type samp_array is array (0 to SYNC-1) of std_logic_vector(DW-1 downto 0);
    signal samp : samp_array := (others => (others => '0'));
    
begin
    
    dout <= samp(SYNC-1);
    
    process(clk)
    begin
        if rising_edge(clk) then
            if en = '1' then
                samp(0) <= din;
                for i in 1 to SYNC-1 loop
                    samp(i) <= samp(i-1);
                end loop;
            end if;
        end if;
    end process;

end Behavioral;

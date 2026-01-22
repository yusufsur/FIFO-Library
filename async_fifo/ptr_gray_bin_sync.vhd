----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/02/2025 09:18:29 PM
-- Design Name: 
-- Module Name: ptr_gray_bin_sync - Behavioral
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

entity ptr_gray_bin_sync is
    generic (
        WIDTH : integer := 10
    );
    port (
        SRC_CLK      : in  std_logic;
        DST_CLK      : in  std_logic;
        SRC_BIN_PTR  : in  std_logic_vector(WIDTH-1 downto 0);
        DST_BIN_PTR  : out std_logic_vector(WIDTH-1 downto 0)
    );
end ptr_gray_bin_sync;

architecture Behavioral of ptr_gray_bin_sync is

    component bin2gray is
        generic(N : integer := 4);
        port(   bin  : in  std_logic_vector(N-1 downto 0);  
                gray : out std_logic_vector(N-1 downto 0)  
        );
    end component;
    
    component gray2bin is
        generic(N : integer := 4);
        port(   gray : in  std_logic_vector(N-1 downto 0);    
                bin  : out std_logic_vector(N-1 downto 0)  
        );
    end component;

    component synchronizer
    generic (
        SYNC : integer;
        DW : integer
    );
    port (
        clk : in std_logic;
        en : in std_logic;
        din : in std_logic_vector(DW-1 downto 0);
        dout : out std_logic_vector(DW-1 downto 0)
    );
    end component;
    
    signal src_gray_ptr_comb : std_logic_vector(WIDTH-1 downto 0);
    signal src_gray_ptr      : std_logic_vector(WIDTH-1 downto 0);
    signal dst_gray_ptr_sync : std_logic_vector(WIDTH-1 downto 0);
    signal dst_bin_ptr_comb  : std_logic_vector(WIDTH-1 downto 0);

begin


    u_bin2gray : bin2gray
        generic map (
            N => WIDTH
        )
        port map (
            bin  => SRC_BIN_PTR,
            gray => src_gray_ptr_comb
        );

    process(SRC_CLK)
    begin
        if rising_edge(SRC_CLK) then
            src_gray_ptr <= src_gray_ptr_comb;
        end if;
    end process;

    u_sync : synchronizer
        generic map (
            SYNC => 2,
            DW   => WIDTH
        )
        port map (
            clk  => DST_CLK,
            en   => '1',
            din  => src_gray_ptr,
            dout => dst_gray_ptr_sync
        );

    u_gray2bin : gray2bin
        generic map (
            N => WIDTH
        )
        port map (
            gray => dst_gray_ptr_sync,
            bin  => dst_bin_ptr_comb
        );
    
    process(DST_CLK)
    begin
        if rising_edge(DST_CLK) then
            DST_BIN_PTR <= dst_bin_ptr_comb;
        end if;
    end process;

end Behavioral;

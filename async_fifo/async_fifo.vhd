----------------------------------------------------------------------------------
-- Company: 
-- Engineer: Yusuf SUR
-- 
-- Create Date: 12/02/2025 09:52:36 PM
-- Design Name: 
-- Module Name: async_fifo - Behavioral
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
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity async_fifo is
    generic (
        DW : integer := 8;
        AW : integer := 10
    );
    port (
        ARSTN   : in  std_logic;
        WR_CLK  : in  std_logic;
        WR_EN   : in  std_logic;
        DIN     : in  std_logic_vector(DW-1 downto 0);
        FULL    : out std_logic;
        RD_CLK  : in  std_logic;
        RD_EN   : in  std_logic;
        DOUT    : out std_logic_vector(DW-1 downto 0);
        EMPTY   : out std_logic
    );
end async_fifo;

architecture Behavioral of async_fifo is

    component synchronizer is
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
    
    component ptr_gray_bin_sync is
        generic (
            WIDTH : integer := 10
        );
        port (
            SRC_CLK      : in  std_logic;
            DST_CLK      : in  std_logic;
            SRC_BIN_PTR  : in  std_logic_vector(WIDTH-1 downto 0);
            DST_BIN_PTR  : out std_logic_vector(WIDTH-1 downto 0)
        );
    end component;

    type dpram_type is array (0 to 2**AW-1) of std_logic_vector(DW-1 downto 0);
    signal dpram : dpram_type;
    
    signal wr_ptr       : std_logic_vector(AW downto 0);
    signal rd_ptr       : std_logic_vector(AW downto 0);
    signal wr_ptr_sync  : std_logic_vector(AW downto 0);
    signal rd_ptr_sync  : std_logic_vector(AW downto 0);
    
    signal wr_srstn     : std_logic_vector(0 downto 0);
    signal rd_srstn     : std_logic_vector(0 downto 0);
    
    signal ARSTN_vec    : std_logic_vector(0 downto 0);
    
    signal FULL_int     : std_logic;
    signal EMPTY_int    : std_logic;

begin

    ARSTN_vec(0) <= ARSTN; --to prevent error while assigning to component, dummy vector 

    synchronizer_wr : synchronizer
        generic map (
            SYNC => 2,
            DW => 1
        )
        port map (
            clk  => WR_CLK,
            en   => '1',
            din  => ARSTN_vec,
            dout => wr_srstn
        );

    synchronizer_rd : synchronizer
        generic map (
            SYNC => 2,
            DW => 1
        )
        port map (
            clk  => RD_CLK,
            en   => '1',
            din  => ARSTN_vec,
            dout => rd_srstn
        );

    process(WR_CLK)
    begin
        if rising_edge(WR_CLK) then
            if wr_srstn(0) = '0' then
                wr_ptr <= (others => '0');
            else
                if FULL_int = '0' and WR_EN = '1' then
                    dpram(to_integer(unsigned(wr_ptr(AW-1 downto 0)))) <= DIN;
                    wr_ptr <= std_logic_vector(unsigned(wr_ptr) + 1);
                end if;
            end if;
        end if;
    end process;

    ptr_gray_bin_sync_wr2rd : ptr_gray_bin_sync
        generic map (
            WIDTH => AW+1
        )
        port map (
            SRC_CLK     => WR_CLK,
            DST_CLK     => RD_CLK,
            SRC_BIN_PTR => wr_ptr,
            DST_BIN_PTR => wr_ptr_sync
        );

    process(RD_CLK)
    begin
        if rising_edge(RD_CLK) then
            if rd_srstn(0) = '0' then
                rd_ptr <= (others => '0');
            else
                if EMPTY_int = '0' and RD_EN = '1' then
                    DOUT <= dpram(to_integer(unsigned(rd_ptr(AW-1 downto 0))));
                    rd_ptr <= std_logic_vector(unsigned(rd_ptr) + 1);
                end if;
            end if;
        end if;
    end process;

    ptr_gray_bin_sync_rd2wr : ptr_gray_bin_sync
        generic map (
            WIDTH => AW+1
        )
        port map (
            SRC_CLK     => RD_CLK,
            DST_CLK     => WR_CLK,
            SRC_BIN_PTR => rd_ptr,
            DST_BIN_PTR => rd_ptr_sync
        );

    EMPTY_int <= '1' when (wr_ptr_sync = rd_ptr) else '0';
    FULL_int  <= '1' when (rd_ptr_sync(AW) /= wr_ptr(AW)) and 
                          (rd_ptr_sync(AW-1 downto 0) = wr_ptr(AW-1 downto 0)) else '0';
    
    EMPTY <= EMPTY_int;
    FULL  <= FULL_int;

end Behavioral;
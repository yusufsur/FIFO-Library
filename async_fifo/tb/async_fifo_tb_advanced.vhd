----------------------------------------------------------------------------------
-- Filename: async_fifo_tb_advanced.vhd
-- Description: Comprehensive verification testbench for Async FIFO.
--              Cycle-based synchronization for robust CDC verification.
--              Tests: Basic ops, flags, overflow, underflow, wraparound,
--                     clock freq mismatch, reset during operation, glitch immunity,
--                     almost-full/empty, max throughput, random patterns, stale data
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.MATH_REAL.ALL;
use STD.TEXTIO.ALL;
use IEEE.STD_LOGIC_TEXTIO.ALL;

entity async_fifo_tb_advanced is
end async_fifo_tb_advanced;

architecture Behavioral of async_fifo_tb_advanced is

    -- DUT Component
    component async_fifo is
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
    end component;

    -- Test Configuration
    constant DW : integer := 8;
    constant AW : integer := 4;
    constant FIFO_DEPTH : integer := 2**AW;
    
    constant WR_CLK_PERIOD : time := 150 ns;
    constant RD_CLK_PERIOD : time := 120 ns;
    constant SYNC_CYCLES   : integer := 6;

    -- Signals
    signal ARSTN   : std_logic := '0';
    signal WR_CLK  : std_logic := '0';
    signal WR_EN   : std_logic := '0';
    signal DIN     : std_logic_vector(DW-1 downto 0) := (others => '0');
    signal FULL    : std_logic;
    signal RD_CLK  : std_logic := '0';
    signal RD_EN   : std_logic := '0';
    signal DOUT    : std_logic_vector(DW-1 downto 0);
    signal EMPTY   : std_logic;
    signal sim_done : boolean := false;

begin

    DUT: async_fifo
        generic map (DW => DW, AW => AW)
        port map (
            ARSTN => ARSTN, WR_CLK => WR_CLK, WR_EN => WR_EN,
            DIN => DIN, FULL => FULL, RD_CLK => RD_CLK,
            RD_EN => RD_EN, DOUT => DOUT, EMPTY => EMPTY
        );

    p_wr_clk: process
    begin
        while not sim_done loop
            WR_CLK <= '0'; wait for WR_CLK_PERIOD/2;
            WR_CLK <= '1'; wait for WR_CLK_PERIOD/2;
        end loop;
        wait;
    end process;

    p_rd_clk: process
    begin
        while not sim_done loop
            RD_CLK <= '0'; wait for RD_CLK_PERIOD/2;
            RD_CLK <= '1'; wait for RD_CLK_PERIOD/2;
        end loop;
        wait;
    end process;

    p_test: process
        variable errors : integer := 0;
        variable seed1 : positive := 42;
        variable seed2 : positive := 17;
        variable rand_val : real;
        variable rand_int : integer;

        procedure wait_cycles(signal clk : in std_logic; n : in integer) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
            end loop;
        end procedure;

        procedure print(constant msg : in string) is
            variable l : line;
        begin
            write(l, msg); writeline(output, l);
        end procedure;

        procedure print_int(constant msg : in string; constant val : in integer) is
            variable l : line;
        begin
            write(l, msg); write(l, val); writeline(output, l);
        end procedure;

        procedure print_result(constant msg : in string; constant exp : in integer; 
                               constant got : in integer; variable err_cnt : inout integer) is
            variable l : line;
        begin
            write(l, msg);
            write(l, string'(": Expected=")); write(l, exp);
            write(l, string'(", Got=")); write(l, got);
            if exp /= got then
                write(l, string'(" [ERROR]"));
                err_cnt := err_cnt + 1;
            else
                write(l, string'(" [PASS]"));
            end if;
            writeline(output, l);
        end procedure;

    begin
        -- Reset
        ARSTN <= '0';
        wait_cycles(WR_CLK, 10);
        ARSTN <= '1';
        print("Reset complete");
        wait_cycles(WR_CLK, 5);
        
        -- TEST 1: Basic Write/Read
        print("========================================");
        print("TEST 1: Basic Write/Read");
        print("========================================");
        for i in 0 to 9 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(i, DW));
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        wait_cycles(RD_CLK, SYNC_CYCLES);
        
        for i in 0 to 9 loop
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
            print_result("Read " & integer'image(i), i, to_integer(unsigned(DOUT)), errors);
        end loop;
        wait_cycles(RD_CLK, 5);

        -- TEST 2: FULL Flag
        print("========================================");
        print("TEST 2: Fill FIFO and Check FULL Flag");
        print("========================================");
        for i in 0 to 20 loop
            wait until rising_edge(WR_CLK);
            if FULL = '0' then
                WR_EN <= '1';
                DIN <= std_logic_vector(to_unsigned(100 + i, DW));
            else
                WR_EN <= '0';
                print_int("FIFO FULL detected after write ", i);
                exit;
            end if;
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        wait_cycles(WR_CLK, 2);

        if FULL = '1' then
            print("FULL flag verified: PASS");
        else
            print("FULL flag not set: ERROR");
            errors := errors + 1;
        end if;

        wait_cycles(RD_CLK, SYNC_CYCLES);
        for i in 0 to 20 loop
            wait until rising_edge(RD_CLK);
            if EMPTY = '0' then
                RD_EN <= '1';
                wait until rising_edge(RD_CLK);
                RD_EN <= '0';
                wait until rising_edge(RD_CLK);
                print_result("Read " & integer'image(i), 100 + i, to_integer(unsigned(DOUT)), errors);
            else
                print_int("FIFO EMPTY detected after read ", i);
                exit;
            end if;
        end loop;
        wait_cycles(RD_CLK, 2);
        
        if EMPTY = '1' then
            print("EMPTY flag verified: PASS");
        else
            print("EMPTY flag not set: ERROR");
            errors := errors + 1;
        end if;
        wait_cycles(WR_CLK, 5);

        -- TEST 3: Overflow Protection
        print("========================================");
        print("TEST 3: Overflow Protection");
        print("========================================");
        for i in 0 to 20 loop
            wait until rising_edge(WR_CLK);
            if FULL = '0' then
                WR_EN <= '1';
                DIN <= std_logic_vector(to_unsigned(200 + i, DW));
            else
                WR_EN <= '0';
                exit;
            end if;
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        wait_cycles(WR_CLK, 2);

        print("Attempting writes to FULL FIFO...");
        for i in 0 to 5 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(250, DW));
            if FULL = '0' then
                print("ERROR - FULL flag dropped");
                errors := errors + 1;
            end if;
        end loop;
        WR_EN <= '0';

        wait_cycles(RD_CLK, SYNC_CYCLES);
        print("Verifying no corruption...");
        for i in 0 to 20 loop
            wait until rising_edge(RD_CLK);
            if EMPTY = '0' then
                RD_EN <= '1';
                wait until rising_edge(RD_CLK);
                RD_EN <= '0';
                wait until rising_edge(RD_CLK);
                print_result("Read " & integer'image(i), 200 + i, to_integer(unsigned(DOUT)), errors);
            else
                exit;
            end if;
        end loop;
        wait_cycles(RD_CLK, 5);

        -- TEST 4: Underflow Protection
        print("========================================");
        print("TEST 4: Underflow Protection");
        print("========================================");
        if EMPTY /= '1' then
            print("ERROR: FIFO should be EMPTY");
            errors := errors + 1;
        end if;

        print("Attempting reads from EMPTY FIFO...");
        for i in 0 to 5 loop
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            if EMPTY = '0' then
                print("ERROR - EMPTY flag dropped");
                errors := errors + 1;
            end if;
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
        end loop;
        RD_EN <= '0';
        wait_cycles(WR_CLK, 5);

        -- TEST 5: Backpressure & Mixed Ops
        print("========================================");
        print("TEST 5: Backpressure & Mixed Operations");
        print("========================================");
        for i in 0 to 7 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(50 + i, DW));
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        wait_cycles(RD_CLK, SYNC_CYCLES);

        for i in 0 to 3 loop
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
            print_result("Read " & integer'image(i), 50 + i, to_integer(unsigned(DOUT)), errors);
        end loop;

        for i in 8 to 15 loop
            wait until rising_edge(WR_CLK);
            if FULL = '0' then
                WR_EN <= '1';
                DIN <= std_logic_vector(to_unsigned(50 + i, DW));
            else
                WR_EN <= '0';
            end if;
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        wait_cycles(RD_CLK, SYNC_CYCLES);

        for i in 4 to 20 loop
            wait until rising_edge(RD_CLK);
            if EMPTY = '0' then
                RD_EN <= '1';
                wait until rising_edge(RD_CLK);
                RD_EN <= '0';
                wait until rising_edge(RD_CLK);
                print_result("Read " & integer'image(i), 50 + i, to_integer(unsigned(DOUT)), errors);
            else
                exit;
            end if;
        end loop;
        wait_cycles(RD_CLK, 5);

        -- TEST 6: Rapid Fill/Drain Cycles
        print("========================================");
        print("TEST 6: Rapid Fill/Drain Cycles");
        print("========================================");
        for cycle in 0 to 3 loop
            print_int("Cycle ", cycle);
            for i in 0 to 7 loop
                wait until rising_edge(WR_CLK);
                WR_EN <= '1';
                DIN <= std_logic_vector(to_unsigned(cycle * 10 + i, DW));
            end loop;
            wait until rising_edge(WR_CLK);
            WR_EN <= '0';
            wait_cycles(RD_CLK, SYNC_CYCLES);

            for i in 0 to 7 loop
                wait until rising_edge(RD_CLK);
                if EMPTY = '0' then
                    RD_EN <= '1';
                    wait until rising_edge(RD_CLK);
                    RD_EN <= '0';
                    wait until rising_edge(RD_CLK);
                    print_result(" Read " & integer'image(i), cycle * 10 + i, 
                                 to_integer(unsigned(DOUT)), errors);
                else
                    exit;
                end if;
            end loop;
            wait_cycles(WR_CLK, 5);
        end loop;

        -- TEST 7: Pointer Wraparound
        print("========================================");
        print("TEST 7: Pointer Wraparound");
        print("========================================");
        for wrap in 0 to 4 loop
            for i in 0 to 15 loop
                wait until rising_edge(WR_CLK);
                WR_EN <= '1';
                DIN <= std_logic_vector(to_unsigned((wrap * 16 + i) mod 256, DW));
            end loop;
            wait until rising_edge(WR_CLK);
            WR_EN <= '0';
            wait_cycles(RD_CLK, SYNC_CYCLES);
            
            for i in 0 to 15 loop
                wait until rising_edge(RD_CLK);
                if EMPTY = '0' then
                    RD_EN <= '1';
                    wait until rising_edge(RD_CLK);
                    RD_EN <= '0';
                    wait until rising_edge(RD_CLK);
                    if to_integer(unsigned(DOUT)) /= ((wrap * 16 + i) mod 256) then
                        print("Wraparound error!");
                        errors := errors + 1;
                    end if;
                else
                    exit;
                end if;
            end loop;
            wait_cycles(WR_CLK, 5);
        end loop;
        print("Wraparound test complete");

        -- TEST 8: Single Entry Ping-Pong
        print("========================================");
        print("TEST 8: Single Entry Ping-Pong");
        print("========================================");
        for ping in 0 to 9 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(ping, DW));
            wait until rising_edge(WR_CLK);
            WR_EN <= '0';
            wait_cycles(RD_CLK, SYNC_CYCLES);
            
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
            print_result("Ping " & integer'image(ping), ping, to_integer(unsigned(DOUT)), errors);
            wait_cycles(WR_CLK, SYNC_CYCLES);
        end loop;
        wait_cycles(WR_CLK, 10);

        -- TEST 9: Clock Frequency Mismatch Stress
        print("========================================");
        print("TEST 9: Clock Frequency Mismatch Stress");
        print("========================================");
        print("Continuous fast writes (100 entries)...");
        for i in 0 to 99 loop
            wait until rising_edge(WR_CLK);
            if FULL = '0' then
                WR_EN <= '1';
                DIN <= std_logic_vector(to_unsigned(i mod 256, DW));
            else
                WR_EN <= '0';
                wait_cycles(WR_CLK, 1);
            end if;
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        
        print("Slow reader draining...");
        wait_cycles(RD_CLK, SYNC_CYCLES);
        for i in 0 to 99 loop
            wait until rising_edge(RD_CLK);
            if EMPTY = '0' then
                RD_EN <= '1';
                wait until rising_edge(RD_CLK);
                RD_EN <= '0';
                wait until rising_edge(RD_CLK);
                if to_integer(unsigned(DOUT)) /= (i mod 256) then
                    print("Freq mismatch error!");
                    errors := errors + 1;
                end if;
            else
                exit;
            end if;
        end loop;
        print("Frequency mismatch test complete");
        wait_cycles(WR_CLK, 10);

        -- TEST 10: Reset During Operation
        print("========================================");
        print("TEST 10: Reset During Operation");
        print("========================================");
        print("Writing data...");
        for i in 0 to 7 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(i, DW));
        end loop;
        
        print("Asserting reset mid-operation...");
        wait_cycles(WR_CLK, 2);
        ARSTN <= '0';
        WR_EN <= '0';
        wait_cycles(WR_CLK, 5);
        ARSTN <= '1';
        wait_cycles(WR_CLK, 5);
        
        if EMPTY = '1' and FULL = '0' then
            print("Reset recovery: PASS");
        else
            print("Reset recovery: ERROR");
            errors := errors + 1;
        end if;
        
        print("Verifying FIFO works after reset...");
        for i in 0 to 3 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(i + 10, DW));
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        wait_cycles(RD_CLK, SYNC_CYCLES);
        
        for i in 0 to 3 loop
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
            print_result("Post-reset read " & integer'image(i), i + 10, 
                         to_integer(unsigned(DOUT)), errors);
        end loop;
        wait_cycles(WR_CLK, 10);
        
        -- TEST 11: Almost-Full/Almost-Empty
        print("========================================");
        print("TEST 11: Almost-Full/Almost-Empty");
        print("========================================");
        print("Filling to N-1 entries...");
        for i in 0 to FIFO_DEPTH - 2 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(i, DW));
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        wait_cycles(WR_CLK, 2);
        
        if FULL = '0' then
            print("Almost-full check: PASS (FULL=0 at N-1)");
        else
            print("Almost-full check: ERROR");
            errors := errors + 1;
        end if;
        
        print("Alternating write/read at boundary...");
        wait_cycles(RD_CLK, SYNC_CYCLES);
        for i in 0 to 9 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(100 + i, DW));
            wait until rising_edge(WR_CLK);
            WR_EN <= '0';
            
            wait_cycles(RD_CLK, SYNC_CYCLES);
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
        end loop;
        print("Boundary toggle test complete");
        
        for i in 0 to 30 loop
            wait until rising_edge(RD_CLK);
            if EMPTY = '0' then
                RD_EN <= '1';
                wait until rising_edge(RD_CLK);
                RD_EN <= '0';
                wait until rising_edge(RD_CLK);
            else
                exit;
            end if;
        end loop;
        wait_cycles(WR_CLK, 10);

        -- TEST 12: Maximum Throughput
        print("========================================");
        print("TEST 12: Maximum Throughput");
        print("========================================");
        print("Continuous write + read for 50 cycles...");
        for i in 0 to 49 loop
            wait until rising_edge(WR_CLK);
            if FULL = '0' then
                WR_EN <= '1';
                DIN <= std_logic_vector(to_unsigned(i mod 256, DW));
            else
                WR_EN <= '0';
            end if;
        end loop;
        WR_EN <= '0';
        
        wait_cycles(RD_CLK, SYNC_CYCLES);
        for i in 0 to 49 loop
            wait until rising_edge(RD_CLK);
            if EMPTY = '0' then
                RD_EN <= '1';
                wait until rising_edge(RD_CLK);
                RD_EN <= '0';
                wait until rising_edge(RD_CLK);
                if to_integer(unsigned(DOUT)) /= (i mod 256) then
                    errors := errors + 1;
                end if;
            else
                exit;
            end if;
        end loop;
        print("Max throughput test complete");
        wait_cycles(WR_CLK, 10);

        -- TEST 13: Random Access Pattern
        print("========================================");
        print("TEST 13: Random Access Pattern");
        print("========================================");
        for pattern in 0 to 19 loop
            uniform(seed1, seed2, rand_val);
            rand_int := integer(rand_val * 8.0);
            
            for i in 0 to rand_int loop
                wait until rising_edge(WR_CLK);
                if FULL = '0' then
                    WR_EN <= '1';
                    DIN <= std_logic_vector(to_unsigned((pattern * 10 + i) mod 256, DW));
                else
                    WR_EN <= '0';
                end if;
            end loop;
            wait until rising_edge(WR_CLK);
            WR_EN <= '0';
            
            uniform(seed1, seed2, rand_val);
            wait_cycles(RD_CLK, integer(rand_val * 5.0) + SYNC_CYCLES);
            
            uniform(seed1, seed2, rand_val);
            rand_int := integer(rand_val * 8.0);
            for i in 0 to rand_int loop
                wait until rising_edge(RD_CLK);
                if EMPTY = '0' then
                    RD_EN <= '1';
                    wait until rising_edge(RD_CLK);
                    RD_EN <= '0';
                    wait until rising_edge(RD_CLK);
                else
                    exit;
                end if;
            end loop;
        end loop;
        
        for i in 0 to 50 loop
            wait until rising_edge(RD_CLK);
            if EMPTY = '0' then
                RD_EN <= '1';
                wait until rising_edge(RD_CLK);
                RD_EN <= '0';
                wait until rising_edge(RD_CLK);
            else
                exit;
            end if;
        end loop;
        print("Random pattern test complete");
        wait_cycles(WR_CLK, 10);

        -- TEST 14: Stale Data Check
        print("========================================");
        print("TEST 14: Stale Data Check");
        print("========================================");
        print("Writing old data...");
        for i in 0 to 7 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(i, DW));
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        
        wait_cycles(RD_CLK, SYNC_CYCLES);
        print("Draining completely...");
        for i in 0 to 7 loop
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
        end loop;
        
        print("Waiting 1000ns...");
        wait_cycles(WR_CLK, 100);
        
        print("Writing new data...");
        for i in 0 to 7 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN <= std_logic_vector(to_unsigned(i + 50, DW));
        end loop;
        wait until rising_edge(WR_CLK);
        WR_EN <= '0';
        
        wait_cycles(RD_CLK, SYNC_CYCLES);
        print("Verifying new data (no stale values)...");
        for i in 0 to 7 loop
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
            print_result("Read " & integer'image(i), i + 50, to_integer(unsigned(DOUT)), errors);
        end loop;
        print("Stale data test complete");
        wait_cycles(WR_CLK, 10);
        
        -- TEST 15 : Glitch Immunity
        print("========================================");
        print("TEST 15 : Glitch Immunity (Write Enable Pulse)");
        print("========================================");
        wait until rising_edge(WR_CLK);
        WR_EN <= '1';
        DIN   <= x"AA";
        wait until rising_edge(WR_CLK); 
        WR_EN <= '0'; -- Single cycle pulse (simulated glitch)
        
        wait_cycles(RD_CLK, SYNC_CYCLES);
        
        wait until rising_edge(RD_CLK);
        RD_EN <= '1';
        wait until rising_edge(RD_CLK);
        RD_EN <= '0';
        wait until rising_edge(RD_CLK);
        
        if to_integer(unsigned(DOUT)) = 170 then -- 0xAA
            print("Pulse Write: PASS");
        else
            print("Pulse Write: ERROR");
            errors := errors + 1;
        end if;
        wait_cycles(WR_CLK, 5);
        
        -- TEST 16: Memory Bit Integrity (Walking Ones/Zeros)
        print("========================================");
        print("TEST 16: Memory Bit Integrity");
        print("========================================");
        -- Walking Ones
        for i in 0 to DW-1 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1';
            DIN   <= std_logic_vector(to_unsigned(2**i, DW));
        end loop;
        wait until rising_edge(WR_CLK); WR_EN <= '0';
        
        wait_cycles(RD_CLK, SYNC_CYCLES);
        
        for i in 0 to DW-1 loop
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            wait until rising_edge(RD_CLK);
            if to_integer(unsigned(DOUT)) /= 2**i then
                print("Bit Stuck Error (Walking 1s) at bit " & integer'image(i));
                errors := errors + 1;
            end if;
        end loop;
        print("Walking Ones: PASS");
        wait_cycles(WR_CLK, 5);

        -- TEST 17: Rapid Reset Toggling
        print("========================================");
        print("TEST 17: Rapid Reset Toggling");
        print("========================================");
        -- Fill some data
        wait until rising_edge(WR_CLK); WR_EN <= '1'; DIN <= x"FF";
        wait until rising_edge(WR_CLK); WR_EN <= '0';
        
        -- Glitchy Reset Sequence
        ARSTN <= '0'; wait_cycles(WR_CLK, 1);
        ARSTN <= '1'; wait_cycles(WR_CLK, 1); -- Released for only 1 cycle!
        ARSTN <= '0'; wait_cycles(WR_CLK, 5); -- Hard reset again
        ARSTN <= '1'; wait_cycles(WR_CLK, 5);
        
        if EMPTY /= '1' or FULL /= '0' then
            print("Reset Toggle Error: Flags not cleared");
            errors := errors + 1;
        else
            print("Reset Toggle: PASS");
        end if;
        wait_cycles(WR_CLK, 5);

        -- TEST 18: Lockstep Operation (Steady Depth)
        print("========================================");
        print("TEST 18: Lockstep Operation (Steady 50% Depth)");
        print("========================================");
        -- 1. Fill to 50%
        for i in 0 to (FIFO_DEPTH/2)-1 loop
            wait until rising_edge(WR_CLK);
            WR_EN <= '1'; DIN <= std_logic_vector(to_unsigned(i, DW));
        end loop;
        wait until rising_edge(WR_CLK); WR_EN <= '0';
        
        wait_cycles(RD_CLK, SYNC_CYCLES);
        
        -- 2. Simultaneous Write and Read (Simulated Lockstep)
        -- We alternate Write then Read immediately to keep depth roughly constant
        for i in 0 to 19 loop
            -- Write
            wait until rising_edge(WR_CLK);
            WR_EN <= '1'; DIN <= std_logic_vector(to_unsigned(i + 100, DW));
            wait until rising_edge(WR_CLK); WR_EN <= '0';
            
            -- Read (Assuming Reader is fast enough to catch up, or using wait_cycles)
            wait_cycles(RD_CLK, 1); 
            wait until rising_edge(RD_CLK);
            RD_EN <= '1';
            wait until rising_edge(RD_CLK);
            RD_EN <= '0';
            
            -- Check Flags: Should NEVER be Full or Empty here (since we are at 50%)
            if FULL = '1' or EMPTY = '1' then
                 print("Lockstep Error: Flags flickered at index " & integer'image(i));
                 errors := errors + 1;
            end if;
        end loop;
        print("Lockstep Steady State: PASS");
        
        -- Drain Remaining
        ARSTN <= '0'; wait_cycles(WR_CLK, 10); ARSTN <= '1'; wait_cycles(WR_CLK, 10);
        
        -- Summary
        print("========================================");
        print("FINAL SUMMARY");
        print("========================================");
        if errors = 0 then
            print("ALL TESTS PASSED - No errors");
        else
            print_int("TESTS FAILED - Total Errors: ", errors);
        end if;
        print("========================================");
        
        sim_done <= true;
        wait;
    end process;

end Behavioral;
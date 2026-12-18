-- Testbench for irrigation_controller.
--
-- Runs a full cycle and checks how long each stage lasts and which outputs are
-- on, then checks that stop interrupts a cycle. Short stage lengths keep the
-- simulation small; the timing rules are the same as on the board.

library ieee;
use ieee.std_logic_1164.all;

entity irrigation_controller_tb is
end entity irrigation_controller_tb;

architecture sim of irrigation_controller_tb is
    constant PERIOD     : time    := 20 ns;   -- 50 MHz
    constant WATER      : natural := 8;
    constant FERTILIZER : natural := 4;

    signal clk         : std_logic := '0';
    signal start_n     : std_logic := '1';
    signal stop_n      : std_logic := '1';
    signal water_motor : std_logic;
    signal fert_motor  : std_logic;
    signal water_led   : std_logic;
    signal fert_led    : std_logic;
    signal done        : boolean := false;

    -- Counts rising edges while the condition holds, up to a limit.
    procedure cycles_while(signal clock : in std_logic; signal s : in std_logic;
                           value : std_logic; variable n : out natural) is
        variable k : natural := 0;
    begin
        while s = value and k < 1000 loop
            wait until rising_edge(clock);
            wait for 1 ns;
            k := k + 1;
        end loop;
        n := k;
    end procedure;

    procedure expect(cond : boolean; msg : string) is
    begin
        assert cond report "FAIL: " & msg severity failure;
        report "ok: " & msg;
    end procedure;
begin

    dut : entity work.irrigation_controller
        generic map (WATER_CYCLES => WATER, FERTILIZER_CYCLES => FERTILIZER)
        port map (clk => clk, start_n => start_n, stop_n => stop_n,
                  water_motor => water_motor, fert_motor => fert_motor,
                  water_led => water_led, fert_led => fert_led);

    clk <= not clk after PERIOD / 2 when not done;

    stimulus : process
        variable n : natural;
    begin
        -- Idle until start is pressed.
        wait for 5 * PERIOD;
        expect(water_motor = '0' and fert_motor = '0' and water_led = '0' and fert_led = '0',
               "everything is off while idle");

        -- Press start for one clock.
        wait until falling_edge(clk);
        start_n <= '0';
        wait until falling_edge(clk);
        start_n <= '1';
        expect(water_motor = '1' and water_led = '1' and fert_motor = '0',
               "start turns on the water motor and its LED");

        -- Watering lasts WATER_CYCLES + 2 clocks: count 0..WATER, then one more to leave.
        cycles_while(clk, water_motor, '1', n);
        expect(n = WATER + 2, "watering lasts WATER_CYCLES + 2 clocks");
        expect(fert_motor = '1' and fert_led = '1' and water_motor = '0',
               "fertilizing follows watering");

        cycles_while(clk, fert_motor, '1', n);
        expect(n = FERTILIZER + 2, "fertilizing lasts FERTILIZER_CYCLES + 2 clocks");
        expect(water_motor = '0' and fert_motor = '0', "back to idle after fertilizing");

        -- Start again, then press stop halfway through watering.
        wait until falling_edge(clk);
        start_n <= '0';
        wait until falling_edge(clk);
        start_n <= '1';
        for i in 1 to WATER / 2 loop
            wait until falling_edge(clk);
        end loop;
        expect(water_motor = '1', "a second cycle starts");
        stop_n <= '0';
        wait until falling_edge(clk);
        expect(water_motor = '0' and fert_motor = '0', "stop returns to idle at once");

        -- Start is ignored while stop is held.
        start_n <= '0';
        wait until falling_edge(clk);
        wait until falling_edge(clk);
        expect(water_motor = '0', "start is ignored while stop is held");
        start_n <= '1';
        stop_n  <= '1';

        wait for 5 * PERIOD;
        report "all checks passed";
        done <= true;
        wait;
    end process;

end architecture sim;

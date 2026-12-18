-- Automatic irrigation controller for the Terasic DE10-Lite (MAX 10 FPGA).
--
-- Press start and the controller waters the plants, then feeds them fertilizer,
-- then waits for the next start:
--
--   IDLE --start--> WATERING (about 10 s) --> FERTILIZING (about 3 s) --> IDLE
--
-- Each stage drives its motor and lights its LED. Holding stop returns to IDLE
-- from any stage. Both buttons are the board's push buttons, which read '0'
-- while pressed.

library ieee;
use ieee.std_logic_1164.all;

entity irrigation_controller is
    generic (
        -- Clock cycles per stage. The defaults give about 10 s and 3 s at 50 MHz;
        -- the testbench uses small values so the simulation stays short.
        WATER_CYCLES      : natural := 500_000_000;
        FERTILIZER_CYCLES : natural := 150_000_000
    );
    port (
        clk         : in  std_logic;   -- 50 MHz board clock
        start_n     : in  std_logic;   -- start button, active low
        stop_n      : in  std_logic;   -- stop button, active low
        water_motor : out std_logic;
        fert_motor  : out std_logic;
        water_led   : out std_logic;
        fert_led    : out std_logic
    );
end entity irrigation_controller;

architecture behaviour of irrigation_controller is
    type state_t is (IDLE, WATERING, FERTILIZING);
    signal state : state_t := IDLE;
    signal count : natural := 0;
begin

    -- State register and stage timer.
    process (clk)
    begin
        if rising_edge(clk) then
            if stop_n = '0' then
                state <= IDLE;
                count <= 0;
            else
                case state is
                    when IDLE =>
                        if start_n = '0' then
                            state <= WATERING;
                            count <= 0;
                        end if;

                    when WATERING =>
                        if count <= WATER_CYCLES then
                            count <= count + 1;
                        else
                            state <= FERTILIZING;
                            count <= 0;
                        end if;

                    when FERTILIZING =>
                        if count <= FERTILIZER_CYCLES then
                            count <= count + 1;
                        else
                            state <= IDLE;
                            count <= 0;
                        end if;
                end case;
            end if;
        end if;
    end process;

    -- Outputs depend only on the state (Moore machine).
    water_motor <= '1' when state = WATERING else '0';
    water_led   <= '1' when state = WATERING else '0';
    fert_motor  <= '1' when state = FERTILIZING else '0';
    fert_led    <= '1' when state = FERTILIZING else '0';

end architecture behaviour;

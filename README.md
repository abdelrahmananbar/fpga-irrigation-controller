# FPGA irrigation controller

An automatic plant‑watering controller written in VHDL for the Terasic **DE10‑Lite** board (Altera MAX 10 FPGA). Press start and it runs the water pump, then the fertilizer pump, lighting an LED for each stage, then waits for the next start. A stop button cancels the cycle at any point.

This was a six‑person team project for the Digital System Design course (CSEN 605) at the German University in Cairo, Winter 2024. The brief asked for the design to run a physical model from the board's I/O, after simulating it first. We built it in Intel Quartus Prime, simulated it in ModelSim, and ran it on the board.

## Behavior

```mermaid
stateDiagram-v2
    direction LR
    [*] --> IDLE
    IDLE --> WATERING: start pressed
    WATERING --> FERTILIZING: after about 10 s
    FERTILIZING --> IDLE: after about 3 s
    WATERING --> IDLE: stop pressed
    FERTILIZING --> IDLE: stop pressed
```

| State | Water motor | Water LED | Fertilizer motor | Fertilizer LED |
|---|---|---|---|---|
| IDLE | off | off | off | off |
| WATERING | **on** | **on** | off | off |
| FERTILIZING | off | off | **on** | **on** |

It is a Moore machine: the outputs depend only on the current state. One clocked process holds the state and a cycle counter. Each stage counts board clock cycles: 500,000,000 for watering (about 10 s at 50 MHz) and 150,000,000 for fertilizing (about 3 s). Stop is synchronous: it takes effect on the next clock edge and holds the controller in IDLE while pressed.

## Simulation

The stage lengths are generics, so the testbench can run the same logic with 8‑cycle and 4‑cycle stages instead of waiting hundreds of millions of cycles. It checks that:

- Everything is off while idle.
- Start turns on the water motor and LED.
- Watering and fertilizing each last exactly the configured number of cycles plus two (one for the count to pass the limit, one to change state).
- Fertilizing follows watering, and the controller returns to idle afterwards.
- Stop ends a cycle immediately, and start is ignored while stop is held.

![Testbench waveform: a full cycle, then a cycle stopped during watering](docs/waveform.png)

In ModelSim, from the project folder:

```tcl
vlib work
vcom -2008 irrigation_controller.vhd irrigation_controller_tb.vhd
vsim irrigation_controller_tb
add wave *
run 1 us
```

Without Quartus or ModelSim, the same testbench also runs in the open‑source simulator [GHDL](https://github.com/ghdl/ghdl). GitHub Actions uses it to run the testbench on every push:

```bash
ghdl -a --std=08 irrigation_controller.vhd irrigation_controller_tb.vhd
ghdl -e --std=08 irrigation_controller_tb
ghdl -r --std=08 irrigation_controller_tb --vcd=wave.vcd
python docs/plot_waveform.py wave.vcd docs/waveform.png   # optional: redraw the diagram
```

## Running on the board

Open `irrigation_controller.qpf` in Quartus Prime Lite (20.1 or later), compile, and program the DE10‑Lite over USB‑Blaster. The pin assignments are in `irrigation_controller.qsf`:

| Signal | Pin | On the board |
|---|---|---|
| `clk` | PIN_P11 | 50 MHz oscillator |
| `start_n` | PIN_A7 | Push button KEY1 |
| `stop_n` | PIN_B8 | Push button KEY0 |
| `water_led` | PIN_A8 | LEDR0 |
| `fert_led` | PIN_A9 | LEDR1 |
| `water_motor` | PIN_W5 | GPIO_[10], header pin 13 |
| `fert_motor` | PIN_AB12 | GPIO_[16], header pin 19 |

The pins are 3.3 V logic and can't power a motor directly, so each motor pin should switch a driver (a transistor or relay module) that runs the motor from its own supply.

## Files

```
irrigation_controller.vhd      the controller
irrigation_controller_tb.vhd   self-checking testbench
irrigation_controller.qpf/.qsf Quartus project and DE10-Lite pin assignments
docs/                          waveform diagram and the script that draws it
```

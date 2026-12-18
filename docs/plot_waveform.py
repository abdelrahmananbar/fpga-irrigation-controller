"""Draw the testbench waveform as a PNG timing diagram.

    ghdl -r --std=08 irrigation_controller_tb --vcd=wave.vcd
    python docs/plot_waveform.py wave.vcd docs/waveform.png
"""
import sys

import matplotlib.pyplot as plt

SIGNALS = ["clk", "start_n", "stop_n", "water_motor", "fert_motor"]
LABELS = {"clk": "clk", "start_n": "start (active low)", "stop_n": "stop (active low)",
          "water_motor": "water motor + LED", "fert_motor": "fertilizer motor + LED"}


def read_vcd(path):
    ids, changes, now, scope = {}, {}, 0, []
    for line in open(path):
        parts = line.split()
        if not parts:
            continue
        if parts[0] == "$scope":
            scope.append(parts[2])
        elif parts[0] == "$upscope":
            scope.pop()
        elif parts[0] == "$var" and len(scope) == 1 and parts[4] in SIGNALS:
            ids[parts[3]] = parts[4]
        elif parts[0].startswith("#"):
            now = int(parts[0][1:])
        elif parts[0][0] in "01uUxXzZ" and parts[0][1:] in ids:
            changes.setdefault(ids[parts[0][1:]], []).append((now, 1 if parts[0][0] == "1" else 0))
    return changes, now


def main(vcd, out):
    changes, end = read_vcd(vcd)
    scale = 1e6  # VCD times are femtoseconds; plot nanoseconds
    fig, ax = plt.subplots(figsize=(11, 3.6), constrained_layout=True)
    for row, name in enumerate(reversed(SIGNALS)):
        points = changes[name] + [(end, changes[name][-1][1])]
        xs, ys = [], []
        for (t0, v), (t1, _) in zip(points, points[1:]):
            xs += [t0 / scale, t1 / scale]
            ys += [row * 1.5 + v, row * 1.5 + v]
        color = "#8a98a6" if name == "clk" else "#0b6e69"
        ax.plot(xs, ys, color=color, linewidth=0.8 if name == "clk" else 1.6)
    ax.set_yticks([row * 1.5 + 0.5 for row in range(len(SIGNALS))])
    ax.set_yticklabels([LABELS[s] for s in reversed(SIGNALS)])
    ax.set_xlabel("Simulation time (ns), with 8-cycle watering and 4-cycle fertilizing")
    ax.set_xlim(0, end / scale)
    for side in ("top", "right", "left"):
        ax.spines[side].set_visible(False)
    ax.tick_params(axis="y", length=0)
    fig.savefig(out, dpi=150)


if __name__ == "__main__":
    main(*sys.argv[1:3])

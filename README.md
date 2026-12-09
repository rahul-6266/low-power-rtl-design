# Low-Power RTL Design (Clock Gating & Power-State Controller)

**Project 07 of the Advanced VLSI Engineering Portfolio 2027**

Synthesizable low-power RTL architecture (`low_power_datapath.v`) featuring a glitch-free **Integrated Clock Gating (ICG)** cell abstraction, idle-detection **Power-State Controller** (`ACTIVE`, `IDLE`, `SLEEP`), wake-up handling, and functional equivalence verification against an ungated reference.

## Power Estimation Methodology & Limitations
- **What Is Measured:** Simulated clock-edge toggle counts (`gated_edges` vs `ungated_edges`) during active bursts and idle sleep windows.
- **Limitation:** RTL clock-toggle reduction demonstrates architectural gating correctness, **not** silicon-level mW power savings (which require standard-cell synthesis, SAIF/VCD switching annotation, and foundry power libraries).

## Running Simulation & Lint

```bash
verilator --lint-only -Wall rtl/low_power_datapath.v
iverilog -g2012 -Wall -o sim_lp.vvp rtl/low_power_datapath.v tb/low_power_tb.sv && vvp sim_lp.vvp
```

## License
MIT — see [LICENSE](LICENSE).

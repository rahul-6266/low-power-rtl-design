# Low-Power RTL Design (Clock Gating & Power-State Controller)

## 1. Project Overview
A synthesizable low-power RTL architecture (`low_power_datapath.v`) featuring a glitch-free **Integrated Clock Gating (ICG)** cell abstraction, an idle-detection **Power-State Controller** (`ACTIVE`, `IDLE`, `SLEEP`), wake-up handling, and functional equivalence verification against an ungated reference.

## 2. Problem Statement
Dynamic clock-tree switching consumes significant power during idle periods; naive `clk & en` gating causes clock glitches, requiring latch-based ICG cells and cycle-accurate wake-up sequencing.

## 3. Architecture
- **`icg_cell`:** Negative-level latch (`if (!clk) en_latched = en || test_en`) driving `gclk = clk & en_latched` for glitch-free clock gating and DFT scan-test bypass (`test_en`).
- **Power-State FSM:** Monitors `data_valid` and `wakeup_req` on always-on `clk`; transitions `ACTIVE` → `IDLE` → `SLEEP` after `IDLE_THRESH` idle cycles, waking immediately on activity.
- **Gated Datapath:** 2-stage pipeline clocked by `gclk`.

## 4. Block Diagram

```mermaid
flowchart LR
    CLK["Always-On clk"] --> FSM["Power-State FSM (ACTIVE/IDLE/SLEEP)"]
    CLK --> ICG["Glitch-Free ICG Cell"]
    FSM -->|"cg_en"| ICG
    ICG -->|"gclk"| DP["2-Stage Gated Datapath"]
```

## 5. RTL Module Descriptions
- `rtl/low_power_datapath.v` — Contains `icg_cell` and `low_power_datapath` (`DATA_WIDTH=16`, `IDLE_THRESH=4`).

## 6. Design Methodology
- Glitch-free latch-based ICG abstraction with DFT `test_en` bypass, separate always-on control vs. gated datapath, and Verilator `-Wall` clean RTL.

## 7. Verification Methodology
- Dual-instance equivalence testbench (`tb/low_power_tb.sv`) comparing `dut_gated` (`lp_enable=1`) against `dut_ungated` (`lp_enable=0`) on every clock cycle while counting `gclk` edges.

## 8. Test Scenarios
- Active burst 1 (8 cycles) → 20-cycle idle window (verifying entry into `PWR_SLEEP`) → `wakeup_req` → active burst 2 (8 cycles) + equivalence check.

## 9. Simulation Instructions

```bash
verilator --lint-only -Wall rtl/low_power_datapath.v
iverilog -g2012 -Wall -o sim_lp.vvp rtl/low_power_datapath.v tb/low_power_tb.sv && vvp sim_lp.vvp
```

## 10. Actual Results
- **Verilator Lint:** 0 warnings/errors.
- **Simulation:** `ALL LOW-POWER RTL TESTS PASSED (Gated clk edges=29 vs Ungated=53)`.

## 11. Known Limitations
- RTL clock-edge toggle reduction demonstrates architectural gating correctness, **not** silicon-level mW power savings (which require standard-cell synthesis, SAIF/VCD switching annotation, and foundry power libraries).

## 12. Future Improvements
- Add multi-domain power-gating isolation cells and UPF/CPF power intent scripts.

## 13. Tools and Versions
- **Verilator:** `5.032`
- **Icarus Verilog:** `-g2012 -Wall` (Ubuntu CI)

## 14. License
MIT — see [LICENSE](LICENSE).

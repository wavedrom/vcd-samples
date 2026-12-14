## NEORV32 Pipeline Viewer Demo

Click a link below to open the demo in VCDrom Online (same trace in **VCD**, **FST**, and **GHW** formats):

* **VCD (Brotli `.vcd.br`)**:
  https://wavedrom.live/?github=wavedrom/vcd-samples/trunk/neorv32/dump.vcd.br&github=wavedrom/vcd-samples/trunk/neorv32/dump.waveql&github=wavedrom/vcd-samples/trunk/neorv32/demo.lst
* **FST (`.fst`)**:
  https://wavedrom.live/?github=wavedrom/vcd-samples/trunk/neorv32/dump.fst&github=wavedrom/vcd-samples/trunk/neorv32/dump.waveql&github=wavedrom/vcd-samples/trunk/neorv32/demo.lst
* **GHW (Gzip `.ghw.gz`)**:
  https://wavedrom.live/?github=wavedrom/vcd-samples/trunk/neorv32/dump.ghw.gz&github=wavedrom/vcd-samples/trunk/neorv32/dump.waveql&github=wavedrom/vcd-samples/trunk/neorv32/demo.lst

3 files used for Pipeline View & Flamegraph:
* `dump.vcd.br` / `dump.fst` / `dump.ghw.gz` — GHDL simulation dumps with pipeline probes
* `dump.waveql` — Waveform Query (signal list) file with Flamegraph & Pipeline RegExps
* `demo.lst` — Assembly listing from `objdump` of NEORV32 `hello_world`

### Inserting Pipeline Probes in VHDL-2008 (`tb.vhd`)

A pair of signals per pipeline stage (`<STAGE>_pc` + `<STAGE>_go`), probed via VHDL-2008 external names and NEORV32's built-in RVFI-compatible `trace_cpu0_o` port without modifying NEORV32 RTL:

```vhdl
-- Pipeline Probes --
if_pc <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ibus_req_o : bus_req_t >>.addr;
if_go <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ibus_req_o : bus_req_t >>.stb;

ex_pc <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ctrl : ctrl_bus_t >>.pc_cur;
ex_go <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ctrl : ctrl_bus_t >>.cpu_exec;

wb_pc <= trace_cpu0.pc_rdata;
wb_go <= trace_cpu0.valid;
```

### How to Build Software & Simulate

CPU design is from:

https://github.com/stnolting/neorv32

Build `hello_world` software image (`neorv32_imem_image.vhd`) and disassembly (`demo.lst`):

```bash
git clone --depth 1 https://github.com/stnolting/neorv32.git /tmp/neorv32
make -C /tmp/neorv32/sw/example/hello_world \
  RISCV_PREFIX=riscv64-unknown-elf- \
  MARCH=rv32imc_zicsr_zifencei \
  clean elf asm image install

cp /tmp/neorv32/rtl/core/neorv32_imem_image.vhd neorv32/
riscv64-unknown-elf-objdump --source --all-headers --demangle --line-numbers --wide \
  /tmp/neorv32/sw/example/hello_world/main.elf > neorv32/demo.lst
```

### Run Simulation

```bash
./action.sh
```

Or reuse an existing local NEORV32 checkout:

```bash
NEORV32_HOME=/tmp/neorv32 ./action.sh
```

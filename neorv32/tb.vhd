-- ================================================================================ --
-- NEORV32 Simple Demo Testbench with Pipeline Probes for VCDrom                    --
-- ================================================================================ --

library ieee;
use ieee.std_logic_1164.all;

library neorv32;
use neorv32.neorv32_package.all;

entity tb is
end entity;

architecture tb_rtl of tb is

  constant CLOCK_FREQUENCY_c : natural := 100_000_000; -- 100 MHz
  constant T_CLK_c           : time    := (1 sec) / CLOCK_FREQUENCY_c;

  signal clock      : std_ulogic := '0';
  signal resetn     : std_ulogic := '0';
  signal uart0_txd  : std_ulogic;
  signal gpio_o     : std_ulogic_vector(31 downto 0);
  signal trace_cpu0 : trace_port_t;

  -- Pipeline Probes (<STAGE>_pc / <STAGE>_go for VCDrom Pipeline Viewer & Flamegraph)
  signal if_pc : std_ulogic_vector(31 downto 0);
  signal if_go : std_ulogic;
  signal ex_pc : std_ulogic_vector(31 downto 0);
  signal ex_go : std_ulogic;
  signal wb_pc : std_ulogic_vector(31 downto 0);
  signal wb_go : std_ulogic;

  -- Bus Probes (valid / ack)
  signal ibus_valid : std_ulogic;
  signal ibus_ready : std_ulogic;
  signal ibus_addr  : std_ulogic_vector(31 downto 0);
  signal dbus_valid : std_ulogic;
  signal dbus_ready : std_ulogic;
  signal dbus_addr  : std_ulogic_vector(31 downto 0);

begin

  -- Clock & Reset --
  clock  <= not clock after T_CLK_c / 2;
  resetn <= '0', '1' after 5 * T_CLK_c;

  -- NEORV32 Processor Instance --
  u0: entity neorv32.neorv32_top
  generic map (
    CLOCK_FREQUENCY  => CLOCK_FREQUENCY_c,
    DUAL_CORE_EN     => false,
    TRACE_PORT_EN    => true,
    BOOT_MODE_SELECT => 2,        -- boot from pre-initialized IMEM
    RISCV_ISA_C      => true,     -- compressed extension
    RISCV_ISA_M      => true,     -- mul/div extension
    RISCV_ISA_Zicntr => true,     -- base counters
    CPU_FAST_MUL_EN  => true,
    CPU_FAST_SHIFT_EN => true,
    IMEM_EN          => true,
    IMEM_SIZE        => 16*1024,
    DMEM_EN          => true,
    DMEM_SIZE        => 8*1024,
    IO_GPIO_NUM      => 8,
    IO_UART0_EN      => true,
    IO_UART0_TX_FIFO => 1024      -- buffer full hello_world output without stalling
  )
  port map (
    clk_i        => clock,
    rstn_i       => resetn,
    trace_cpu0_o => trace_cpu0,
    gpio_o       => gpio_o,
    uart0_txd_o  => uart0_txd
  );

  -- Pipeline Probes --
  if_pc <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ibus_req_o : bus_req_t >>.addr;
  if_go <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ibus_req_o : bus_req_t >>.stb;

  ex_pc <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ctrl : ctrl_bus_t >>.pc_cur;
  ex_go <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ctrl : ctrl_bus_t >>.cpu_exec;

  wb_pc <= trace_cpu0.pc_rdata;
  wb_go <= trace_cpu0.valid;

  -- Instruction & Data Bus Probes --
  ibus_valid <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ibus_req_o : bus_req_t >>.stb;
  ibus_ready <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ibus_rsp_i : bus_rsp_t >>.ack;
  ibus_addr  <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.ibus_req_o : bus_req_t >>.addr;

  dbus_valid <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.dbus_req_o : bus_req_t >>.stb;
  dbus_ready <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.dbus_rsp_i : bus_rsp_t >>.ack;
  dbus_addr  <= << signal .tb.u0.core_complex_gen(0).core_complex_inst.cpu_inst.dbus_req_o : bus_req_t >>.addr;

end architecture;

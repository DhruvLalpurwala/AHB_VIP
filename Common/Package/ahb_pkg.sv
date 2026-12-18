//`include "../Interface/ahb_if.sv"
package ahb_pkg;
  timeunit 1ns;
  timeprecision 1ps;
`include "uvm_macros.svh"
  import uvm_pkg::*;
  import ahb_global_pkg::*;

typedef virtual ahb_if vif;
`include "../Seq_Item/ahb_seq_item.sv"
`include "../../Sequence/ahb_m_sequence.sv"
`include "../../VIP/Master/ahb_m_sequencer.sv"
`include "../../VIP/Master/ahb_m_driver.sv"
`include "../../VIP/Master/ahb_m_monitor.sv"
`include "../../VIP/Master/ahb_m_agent.sv"
`include "../../VIP/Slave/ahb_s_sequencer.sv"
`include "../../VIP/Slave/ahb_s_driver.sv"
`include "../../VIP/Slave/ahb_s_monitor.sv"
`include "../../VIP/Slave/ahb_s_agent.sv"
`include "../../Test/Env/ahb_scoreboard.sv"
`include "../../Test/Env/ahb_coverage.sv"
`include "../../Test/Env/ahb_env.sv"
`include "../../Test/ahb_report_catcher.sv"
`include "../../Test/ahb_test.sv"

endpackage

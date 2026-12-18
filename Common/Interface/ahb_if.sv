import ahb_global_pkg::*;
`timescale 1ns/1ps

interface ahb_if(input logic HCLK, HRESETn, HRESETns);
  
  logic [ADDR_WIDTH - 1:0] HADDR;
  logic [DATA_WIDTH - 1:0] HWDATA;
  logic HWRITE;
  logic [2:0] HBURST;
  logic [2:0] HSIZE;
  logic [1:0] HTRANS;
  logic [(DATA_WIDTH/8)-1:0] HWSTRB;
  logic [DATA_WIDTH - 1:0] HRDATA;
  logic HREADYOUT;
  logic HRESP;

  clocking ahb_m_driver_cb @(posedge HCLK);
    default input #1step output #0;
    output HADDR;
    output HWDATA;
    output HWRITE;
    output HBURST;
    output HSIZE;
    output HTRANS;
    output HWSTRB;
    input HRDATA;
    input HREADYOUT;
    input HRESP;
  endclocking
  
  clocking ahb_s_driver_cb @(posedge HCLK);
    default input #1step output #0;
    output HRDATA;
    output HREADYOUT;
    output HRESP;
    input HADDR;
    input HWDATA;
    input HWRITE;
    input HBURST;
    input HSIZE;
    input HTRANS;
    input HWSTRB;
  endclocking

  clocking ahb_m_monitor_cb @(posedge HCLK);
    default input #1step;
    input HRDATA;
    input HREADYOUT;
    input HRESP;
    input HADDR;
    input HWDATA;
    input HWRITE;
    input HBURST;
    input HSIZE;
    input HTRANS;
    input HWSTRB;
  endclocking
  
  clocking ahb_s_monitor_cb @(posedge HCLK);
    default input #1step;
    input HRDATA;
    input HREADYOUT;
    input HRESP;
    input HADDR;
    input HWDATA;
    input HWRITE;  
    input HBURST;
    input HSIZE;
    input HTRANS;
    input HWSTRB;
  endclocking
  
  modport AHB_M_DRIVER  (clocking ahb_m_driver_cb, input HCLK, HRESETn);
  modport AHB_S_DRIVER  (clocking ahb_s_driver_cb, input HCLK, HRESETn);
  modport AHB_M_MONITOR (clocking ahb_m_monitor_cb, input HCLK, HRESETn);
  modport AHB_S_MONITOR (clocking ahb_s_monitor_cb, input HCLK, HRESETn);

                                                     //////--ASSERTIONS--////////
  localparam IDLE   = 2'b00;
  localparam BUSY   = 2'b01;
  localparam NONSEQ = 2'b10;
  localparam SEQ    = 2'b11;

  localparam INCR = 3'b001;
  localparam INCR4 = 3'b011;
  localparam INCR8 = 3'b101;
  localparam INCR16 = 3'b111;



  //Check HREADY and HTRANS is 0 while HRESETn is 0
  property reset_condition;
          @(posedge HCLK) (!HRESETn) |=> (HTRANS == IDLE && HREADYOUT == 1'b1);
  endproperty

  reset: assert property (reset_condition)
         //else $error("[%0t] Protocol violation: HTRANS is not IDLE and HREADY is not 1 at reset is 0", $time);
         else uvm_pkg::uvm_report_error("AHB_ASSERT", $sformatf("Protocol violation: HTRANS is not IDLE and HREADY is not 1 at reset is 0 at time %0t", $time));

  // Check that address and control signals stay stable during wait states (HREADYOUT == 0)
  property stable_addr;
    @(posedge HCLK) disable iff (!HRESETn)
      (!HREADYOUT && !HRESP && (HTRANS inside {NONSEQ, SEQ})) |=> 
        $stable(HADDR) && $stable(HWRITE) && $stable(HSIZE) && $stable(HBURST);
  endproperty

  hready_low_addr: assert property (stable_addr)
    	      //else $error("[%0t] Protocol violation: Address and control signals not stable during HREADY low", $time);
              else uvm_pkg::uvm_report_error("AHB_ASSERT", $sformatf("Protocol violation: Address and control signals not stable during HREADY low at time %0t", $time));

  // Check that data stay stable during wait states (HREADYOUT == 0)
  property stable_data;
          @(posedge HCLK) disable iff (!HRESETn)
          (!HREADYOUT && !HRESP && $past(HWRITE) && $past(HTRANS inside {NONSEQ, SEQ})) |=> $stable(HWDATA);
  endproperty
  hready_low_data: assert property (stable_data)
         else uvm_pkg::uvm_report_error("AHB_ASSERT", $sformatf("Protocol violation: HWDATA changed while HREADY was LOW during a write at time %0t", $time));
   
  //Check HBURST -> Single, HTRANS -> IDLE or NONSEQ
  property single_burst_next_trans;
        @(posedge HCLK) disable iff (!HRESETn)
        (HBURST == SINGLE && HREADYOUT) |=> (HTRANS inside {IDLE, NONSEQ});
  endproperty
  single_burst: assert property (single_burst_next_trans)
         else uvm_pkg::uvm_report_error("AHB_ASSERT", $sformatf("Protocol violation: SINGLE burst followed by SEQ or BUSY at time %0t", $time));

  //Check address should not cross 1kb boundary
  property one_kb_addr_boundary_cross;
  @(posedge HCLK) disable iff (!HRESETn)
        (HTRANS inside {SEQ}) |-> (HADDR[ADDR_WIDTH-1:10] == $past(HADDR[ADDR_WIDTH-1:10]));
  endproperty
    one_kb_boundary_cross: assert property (one_kb_addr_boundary_cross)
         else uvm_pkg::uvm_report_error("AHB_ASSERT", $sformatf("Protocol violation: 1KB Boundary Crossed! Prev HADDR: 0x%0h, Curr HADDR: 0x%0h at time %0t",$past(HADDR),HADDR,$time));

  //check alignment of address with size
  property aligned_addr;
  @(posedge HCLK) disable iff (!HRESETn)
  	(HREADYOUT && HTRANS inside {NONSEQ, SEQ}) |-> ((HADDR & ((1 << HSIZE) - 1)) == 0);
  endproperty
    addr_aligned: assert property (aligned_addr)
         else uvm_pkg::uvm_report_error("AHB_ASSERT", $sformatf("Protocol violation: Address is not aligned with HSIZE at time %0t",$time));


  ///incr burst
  //property incr_burst;   
  //@(posedge HCLK) disable iff (!HRESETn)
  //      (HREADYOUT && HWRITE && HTRANS inside {NONSEQ, SEQ} && HBURST inside {INCR, INCR4, INCR8, INCR16}) |=> 
  //      		(HADDR == $past(HADDR) + (1 << $past(HSIZE)));
  //endproperty
  //  burst_transfer: assert property(incr_burst)
  //       else uvm_pkg::uvm_report_error("AHB_ASSERT", $sformatf("Protocol violation: Address is not incremented in burst transfer Prev HADDR: 0x%0h, Curr HADDR: 0x%0h at time %0t",$past(HADDR),HADDR,$time));

  property err_resp_t_idle;
  @(posedge HCLK) disable iff (!HRESETn)
  		(HREADYOUT && HRESP) |-> HTRANS == IDLE; 
  endproperty
    err_resp_idle_trans: assert property(err_resp_t_idle)
         else uvm_pkg::uvm_report_error("AHB_ASSERT", $sformatf("Protocol violation: Hreadyout high and response error the transfer type is not IDLE at time %0t",$time));

endinterface

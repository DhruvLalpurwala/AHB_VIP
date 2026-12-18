import ahb_pkg::*;
import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../Interface/ahb_if.sv"
`timescale 1ns/1ps

module tb;
  bit HCLK;
  bit HRESETn;
  bit HRESETns;
  bit RESET;
  real CLK_FREQ;
  real CLK_PERIOD;

  initial begin
      if ($value$plusargs("CLOCK_FREQUENCY=%f", CLK_FREQ))
	  /////Calculation for clk generation 
	  CLK_PERIOD = 1000.0/CLK_FREQ;                     ///10^-9 * 10^6 -> 10^-3 
  end
 
  always #(CLK_PERIOD/2) HCLK = ~HCLK;

  initial begin
    // Format: (units_number, precision_number, suffix_string, minimum_field_width)
    $timeformat(-9, 0, " ns", 10);
  end
  
  
  initial begin
  	HRESETn  = 1'b0;
    HRESETns = 1'b0;
	repeat(4)
	 @(posedge HCLK);
    HRESETn  = 1'b1;
    HRESETns = 1'b1;
  end
   
  initial begin
      if ($value$plusargs("RESET_INSERT=%b", RESET))               //Plusarg for reset

	  if (RESET) begin
            int reset_delay;
            int reset_duration;

            reset_delay = $urandom_range(7, 10);
            reset_duration = $urandom_range(2, 10);

            repeat (reset_delay)     //wait till reset_delay
            @(negedge vif.HCLK);
			//after reset_delay both reset low
            HRESETn  = 1'b0;  
            HRESETns = 1'b0;
			
            repeat (reset_duration)  //wait tll reset_duration
            @(negedge vif.HCLK);
			//after reset_duration both reset high
            HRESETn  = 1'b1;
            HRESETns = 1'b1;
	  end
  end
  
  ahb_if vif (HCLK, HRESETn, HRESETns);
  
  initial begin
    $dumpfile("dump.vcd"); 
    $dumpvars();
  end
  
  initial begin
    uvm_config_db#(virtual ahb_if)::set(null, "*", "vif", vif);
    run_test();
  end
endmodule

import ahb_pkg::*;
import uvm_pkg::*;
`include "../Interface/ahb_if.sv"

module tb;
  bit HCLK;
  bit HRESETn;
  bit HRESETns;
  bit RESET;
 
  always #5 HCLK = ~HCLK;
  
  initial begin
    HRESETn  = 1'b1;
    HRESETns = 1'b1;
  end

  initial begin
      if ($value$plusargs("RESET_INSERT=%b", RESET)) begin                //Plusarg for reset
        `uvm_info("SEQ", $sformatf("Found RESET: %0b", RESET), UVM_NONE)
      end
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
    uvm_config_db#(virtual ahb_if)::set(null, "*", "vif", vif);
    $dumpfile("dump.vcd"); 
    $dumpvars;
  end
  
  initial begin
    run_test("ahb_test");
  end
endmodule

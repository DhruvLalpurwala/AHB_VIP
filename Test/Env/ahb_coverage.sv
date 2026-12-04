class ahb_coverage extends uvm_subscriber#(ahb_seq_item);
  `uvm_component_utils(ahb_coverage)
  ahb_seq_item tx;
  bit [DATA_WIDTH-1:0] hwstrb;
  
  covergroup ahb_cvg;
	option.per_instance = 1;
	cp_write : coverpoint tx.HWRITE {
		bins write = {1};
		bins read = {0};
		
		bins wr_to_rd = (1 => 0);
		bins rd_to_wr = (0 => 1);
		bins wr_to_wr = (1 => 1);
		bins rd_to_rd = (0 => 0);
	}
	
	cp_trans : coverpoint tx.HTRANS {
		bins idle = {IDLE};
		bins busy = {BUSY};
		bins non_seq = {NONSEQ};
		bins seq = {SEQ};
                
		bins nonseq_to_seq = (NONSEQ => SEQ);
		bins idle_to_nonseq = (IDLE => NONSEQ);
		bins seq_to_nonseq = (SEQ => NONSEQ);
		bins seq_to_busy = (SEQ => BUSY);
		bins busy_to_seq = (BUSY => SEQ);
	}
	cp_size : coverpoint tx.HSIZE {
		bins bit_8 = {BIT_8};
		bins bit_16 = {BIT_16};
		bins bit_32 = {BIT_32};
		ignore_bins bit_64 = {BIT_64};
		ignore_bins bit_128 = {BIT_128};
		ignore_bins bit_256 = {BIT_256};
		ignore_bins bit_512 = {BIT_512};
		ignore_bins bit_1024 = {BIT_1024};
	}
	cp_burst : coverpoint tx.HBURST {
		bins single = {SINGLE};
		bins incr = {INCR};
		bins incr4 = {INCR4};
		bins incr8 = {INCR8};
		bins incr16 = {INCR16};
		bins wrap4 = {WRAP4};
		bins wrap8 = {WRAP8};
		bins wrap16 = {WRAP16};
	}
	cp_addr : coverpoint tx.HADDR {
		bins low_addr_range = {[32'h0000_0000 : 32'h5555_5555]};
		bins mid_addr_range = {[32'h5555_5556 : 32'hAAAA_AAAA]};
		bins high_addr_range = {[32'hAAAA_AAAB: 32'hFFFF_FFFF]};
		bins zeros = {32'h0000_0000};
		bins ones = {32'hFFFF_FFFF};
		bins mid_addr_5 = {32'h5555_5555};
		bins mid_addr_A = {32'hAAAA_AAAA};
	}
	cp_ready : coverpoint tx.HREADYOUT {
		bins ready = {1};
		bins wait_state = {0};
	}	
	cp_resp : coverpoint tx.HRESP {
		bins ok = {0};
		bins error = {1};
	}
	cp_strb : coverpoint hwstrb {
		bins strb[] = {[0:15]};
        }		

	burst_x_size: cross cp_burst, cp_size;
	write_x_burst: cross cp_write, cp_burst;
	size_x_addr: cross cp_size, cp_addr;	
	write_x_addr: cross cp_write, cp_addr;	
	write_x_size: cross cp_write, cp_size;
	general: cross cp_write, cp_addr, cp_size, cp_burst;

  endgroup

  function new(string name = "ahb_coverage", uvm_component parent = null);
    super.new(name, parent);
    ///Covergroup new()
    ahb_cvg = new();
    ahb_cvg.set_inst_name($sformatf("%s.ahb_cov", get_full_name()));
  endfunction

  function void write(ahb_seq_item t);
     ///sample
    tx = t;
    foreach(t.HWSTRB[i]) begin
	hwstrb = t.HWSTRB[i];
    end
    ahb_cvg.sample();
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("COVERAGE", $sformatf("AHB coverage: %0.2f%%", ahb_cvg.get_inst_coverage()), UVM_LOW)
  endfunction

endclass

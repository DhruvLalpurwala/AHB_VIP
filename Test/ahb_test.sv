class ahb_test extends uvm_test;
  `uvm_component_utils(ahb_test)
  
  ahb_env e;             //instance of environment
  ahb_m_sequence seq;    //instance of seq
  virtual ahb_if vif;    //interface

  bit disable_assertions;  //assertions disable

  string mem_file_path;    //memory path for preload memory
  bit [7:0] temp_fixed_mem [1024];  //temp memory where data will load
  
  function new(string name = "ahb_test",uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    e = ahb_env::type_id::create("e",this);
    
    if(!uvm_config_db#(virtual ahb_if)::get(this, "*", "vif", vif))  //Get the interface through config db
    `uvm_fatal("NO_VIF",{"virtual interface must be set for: ",get_full_name(),".vif"});

    if ($value$plusargs("MEM_INIT_FILE=%s", mem_file_path)) begin    //get the memory data path if preload memory
      `uvm_info("TEST", $sformatf("Found MEM_INIT_FILE plusarg: %s", mem_file_path), UVM_LOW)
    end

	if ($value$plusargs("DISABLE_ASSERTIONS=%b", disable_assertions)) begin  //assertions enable and disbale
        `uvm_info("DISABLE_ASSERT", $sformatf("Disable assertion: %0b", disable_assertions), UVM_NONE)
	end
 	if (disable_assertions) begin
  		 $assertoff(0, tb.ahb_if);       //assertion off if disable assertions is 1
    	 `uvm_info("ASSERTION", "ahb assertions disabled", UVM_MEDIUM)
  	end
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
  	super.end_of_elaboration_phase(phase);
	uvm_top.print_topology();
  endfunction

  function void start_of_simulation_phase(uvm_phase phase);
    super.start_of_simulation_phase(phase);
    if (mem_file_path != "") begin            //if file is there
      $readmemh(mem_file_path, temp_fixed_mem);  //read memory file and copy to temp memory
      `uvm_info("Test", "Local memory model preloaded successfully", UVM_LOW)
       foreach (temp_fixed_mem[i]) begin 
         e.s_agnt.s_drv.mem[i] = temp_fixed_mem[i];    //copy temp memory data to slave mem
         e.scob.sco_mem[i] = temp_fixed_mem[i];     //copy temp memory data to scoreboard ref memory
       end
    end
  endfunction
  
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

 	//if (disable_assertions) begin
  	//	 $assertoff(0, tb.ahb_if);       //assertion off if disable assertions is 1
    //	 `uvm_info("ASSERTION", "ahb assertions disabled", UVM_MEDIUM)
  	//end

	wait (vif.HRESETn && vif.HRESETns);
  	seq = ahb_m_sequence::type_id::create("seq"); 
	//@(posedge vif.HCLK);
    seq.start(e.m_agnt.m_seqr);         //seq start
	
    phase.get_objection().set_drain_time(this, 200ns);
    phase.drop_objection(this);
  endtask

endclass

                     //////Error injecting using force and release for scoreboard fail
class error_inject_fr extends ahb_test;
  `uvm_component_utils(error_inject_fr)

  ahb_err_demoter err_demot;

  function new(string name = "error_inject_fr",uvm_component parent = null);
    super.new(name, parent);
  endfunction

 
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
		err_demot = ahb_err_demoter::type_id::create("err_demot");  
    	uvm_report_cb::add(null, err_demot);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
	wait (vif.HRESETn && vif.HRESETns);
    seq = ahb_m_sequence::type_id::create("seq");

	fork
    	begin 
			seq.start(e.m_agnt.m_seqr);
		end

		begin
			do begin
			  @(posedge vif.HCLK);
			end while (!(vif.HRESETn == 1'b1 && (vif.HTRANS inside {2'b10, 2'b11}) && vif.HWRITE == 1'b0));
			 
			@(posedge vif.HCLK);

			if (!uvm_hdl_force("vif.HRDATA", 32'h5555_5555)) begin
			  `uvm_error("READ_FORCE", "Failed to force HRDATA")
			end

			repeat (3) begin 
			@(posedge vif.HCLK);
			end
			
			if (!uvm_hdl_release("vif.HRDATA")) begin
			  `uvm_error("READ_FORCE", "Failed to release HRDATA")
			end
		end
	join


    phase.get_objection().set_drain_time(this, 200ns);
    phase.drop_objection(this);

  endtask
endclass

                                   //////Error inject using callbacks for scoreboard fail
class error_inject_cb extends ahb_test;
  `uvm_component_utils(error_inject_cb)

  ahb_err_demoter err_demot;
  corrupt_hrdata crr_cb;

  function new(string name = "error_inject_cb",uvm_component parent = null);
    super.new(name, parent);
  endfunction

 
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
		err_demot = ahb_err_demoter::type_id::create("err_demot");  
    	uvm_report_cb::add(null, err_demot);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
		crr_cb = corrupt_hrdata::type_id::create("crr_cb");
		uvm_callbacks#(ahb_s_monitor, monitor_cb)::add(e.s_agnt.s_mon, crr_cb);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
	wait (vif.HRESETn && vif.HRESETns);
    seq = ahb_m_sequence::type_id::create("seq");
	seq.start(e.m_agnt.m_seqr);
    phase.get_objection().set_drain_time(this, 200ns);
    phase.drop_objection(this);

  endtask
endclass


                                   //////Burst fail using callbacks
class error_burst extends ahb_test;
  `uvm_component_utils(error_burst)

  ahb_err_demoter err_demot;
  invalid_burst err_burst;

  function new(string name = "error_burst",uvm_component parent = null);
    super.new(name, parent);
  endfunction

 
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
		err_demot = ahb_err_demoter::type_id::create("err_demot");  
    	uvm_report_cb::add(null, err_demot);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
		err_burst = invalid_burst::type_id::create("err_burst");
		uvm_callbacks#(ahb_m_driver, driver_cb)::add(e.m_agnt.m_drv, err_burst);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
	wait (vif.HRESETn && vif.HRESETns);
    seq = ahb_m_sequence::type_id::create("seq");
	seq.start(e.m_agnt.m_seqr);
    phase.get_objection().set_drain_time(this, 200ns);
    phase.drop_objection(this);

  endtask
endclass


								///////Dynamic reset test
class reset_test extends ahb_test;
  `uvm_component_utils(reset_test)

  function new(string name = "reset_test",uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

	forever begin
		wait (vif.HRESETn && vif.HRESETns);
		seq = ahb_m_sequence::type_id::create("seq");  
    fork
		begin
        	seq.start(e.m_agnt.m_seqr);         //Seq start
		end
		begin
			@(negedge vif.HRESETn or negedge vif.HRESETns);   //Both Reset low
			seq.kill();     //Sequence kill
		end
    join_any
	disable fork;
		if(vif.HRESETn && vif.HRESETns) break;     //if both reset high the forever breaks
	end

    phase.get_objection().set_drain_time(this, 200ns);
    phase.drop_objection(this);
  endtask

endclass

                                ////Task based write and read
class wr_rd_test extends ahb_test;
  `uvm_component_utils(wr_rd_test)

  bit[ADDR_WIDTH-1:0] l_addr;
  bit [DATA_WIDTH-1:0] data_q[$];  
  bit [2:0] burst;
  bit [2:0] size;

  int num_trans;

  function new(string name = "wr_rd_test",uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

	for (int j = 0; j < 7; j++) begin
		burst = $urandom_range(0, 7);
    	size = $urandom_range(0, 2);
    	l_addr = $urandom_range(32'h1000, 32'h2000);

    	case (burst)
    	  3'b000: num_trans = 1;   // SINGLE
    	  3'b001: num_trans = 32;  // INCR
    	  3'b010: num_trans = 4;   // WRAP4
    	  3'b011: num_trans = 4;   // INCR4
    	  3'b100: num_trans = 8;   // WRAP8
    	  3'b101: num_trans = 8;   // INCR8
    	  3'b110: num_trans = 16;  // WRAP16
    	  3'b111: num_trans = 16;  // INCR16
    	endcase

    	data_q.delete();

    	for (int i = 0; i < num_trans; i++) begin
    	  data_q.push_back($urandom);
    	end
		write(l_addr, data_q, size, burst);
		read (l_addr, {}, size, burst);
	end
	
    phase.get_objection().set_drain_time(this, 200ns);
    phase.drop_objection(this);
  endtask

  task write (input bit[ADDR_WIDTH-1:0] addr, input bit[DATA_WIDTH-1:0] wdata [$],input bit[2:0] size, input bit[2:0] burst);
	wait (vif.HRESETn && vif.HRESETns);
  	seq = ahb_m_sequence::type_id::create("seq"); 
	seq.write = 1;
	seq.addr = addr;
	seq.wdata = wdata;
	seq.size = size;
	seq.burst = burst;
    seq.start(e.m_agnt.m_seqr);         //seq start
  endtask

  task read (input bit[ADDR_WIDTH-1:0] addr, input bit[DATA_WIDTH-1:0] wdata [$], input bit[2:0] size, input bit[2:0] burst);
	wait (vif.HRESETn && vif.HRESETns);
  	seq = ahb_m_sequence::type_id::create("seq"); 
	seq.write = 0;
	seq.addr = addr;
	seq.wdata = wdata;
	seq.size = size;
	seq.burst = burst;
    seq.start(e.m_agnt.m_seqr);         //seq start
  endtask

endclass


													//Data Pattern
class data_pattern_test extends ahb_test;
  `uvm_component_utils(data_pattern_test)
  ahb_data_pattern ptrn;

  function new(string name = "data_pattern_test",uvm_component parent = null);
    super.new(name, parent);
  endfunction
 
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

	wait (vif.HRESETn && vif.HRESETns);
    ptrn = ahb_data_pattern::type_id::create("ptrn");
	assert(ptrn.randomize());
	ptrn.start(e.m_agnt.m_seqr);

    phase.get_objection().set_drain_time(this, 200ns);
    phase.drop_objection(this);

  endtask
endclass

											////wait state stability
class wait_state_stable extends ahb_test;
  `uvm_component_utils(wait_state_stable)

  ahb_err_demoter err_demot;

  function new(string name = "wait_state_stable",uvm_component parent = null);
    super.new(name, parent);
  endfunction

 
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
		err_demot = ahb_err_demoter::type_id::create("err_demot");  
    	uvm_report_cb::add(null, err_demot);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
	wait (vif.HRESETn && vif.HRESETns);
    seq = ahb_m_sequence::type_id::create("seq");

	fork
    	begin 
			seq.start(e.m_agnt.m_seqr);
		end

		begin
			do begin
			  @(posedge vif.HCLK);
			end while (vif.HREADYOUT);
			 
			if (!uvm_hdl_force("vif.HADDR", 32'h5555_5555)) begin
			  `uvm_error("ADDR_FORCE", "Failed to force HADDR")
			end
			if (!uvm_hdl_force("vif.HSIZE", 3'b0)) begin
			  `uvm_error("SIZE_FORCE", "Failed to force HSIZE")
			end
			if (!uvm_hdl_force("vif.HTRANS", 2'b0)) begin
			  `uvm_error("TRANS_FORCE", "Failed to force HTRANS")
			end
			
			@(posedge vif.HCLK);
			
			if (!uvm_hdl_release("vif.HADDR")) begin
			  `uvm_error("ADDR_FORCE", "Failed to release HADDR")
			end
			if (!uvm_hdl_release("vif.HSIZE")) begin
			  `uvm_error("SIZE_FORCE", "Failed to release HSIZE")
			end
			if (!uvm_hdl_release("vif.HTRANS")) begin
			  `uvm_error("TRANS_FORCE", "Failed to release HTRANS")
			end
			
		end
	join


    phase.get_objection().set_drain_time(this, 200ns);
    phase.drop_objection(this);

  endtask
endclass


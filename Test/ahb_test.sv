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
  
  virtual function void build_phase(uvm_phase phase);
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
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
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
    //uvm_objection  l_obj = phase.get_objection();
    phase.raise_objection(this);
    //l_obj.display_objections();

 	if (disable_assertions) begin
  		 $assertoff(0, tb.ahb_if);       //assertion off if disable assertions is 1
    	 `uvm_info("ASSERTION", "AHB assertions disabled", UVM_MEDIUM)
  	end

	forever begin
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

    phase.get_objection().set_drain_time(this, 200ps);
    phase.drop_objection(this);
    //l_obj.display_objections();
  endtask

endclass

                     //////Error injecting
class error_inject extends ahb_test;
  `uvm_component_utils(error_inject)

  ahb_err_demoter err_demot;

  function new(string name = "error_inject",uvm_component parent = null);
    super.new(name, parent);
  endfunction

 
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
		err_demot = ahb_err_demoter::type_id::create("err_demot");  
    	uvm_report_cb::add(null, err_demot);
	endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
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


    phase.get_objection().set_drain_time(this, 200ps);
    phase.drop_objection(this);

  endtask
endclass




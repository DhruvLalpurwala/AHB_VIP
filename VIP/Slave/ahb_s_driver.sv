  ////File Name: ahb_s_driver.sv
  ////Author Name: Dhruv Lalpurwala
  ////Propetier Name: ASICraft Technologies LLP
  ////Description: This Slave driver same the address, control signals and data and store it in memory
  //// at the time of read it drives the read data, readyout and response signal 
  /////////////////////////////////////////////////////

`define DRIVE_IF_S vif.ahb_s_driver_cb  //define clocking block

class ahb_s_driver extends uvm_driver#(ahb_seq_item);
  `uvm_component_utils(ahb_s_driver)
  
  virtual ahb_if vif;    //interface handle
  semaphore done = new(0);//semaphore for handling the pipeline
  
  logic [7:0] mem [bit[1023:0]];  //Memory to store the data at address
  bit [ADDR_WIDTH-1:0] addr_q [$];     //Address queue for sync the data and address
  bit [ADDR_WIDTH-1:0] current_addr;   //current address
  int bytes;                          
  bit error_resp = 0;

  function new(string name = "ahb_s_driver", uvm_component parent = null);
    super.new(name,parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ///Get the interface
    if(!uvm_config_db#(virtual ahb_if)::get(this, "*", "vif", vif))   //Get the interface through config db
      `uvm_fatal("NO_VIF",{"virtual interface must be set for: ",get_full_name(),".vif"});
  endfunction

  task run_phase(uvm_phase phase);
    init();  //task performs the initialization of signals
	forever begin
    wait_for_reset(); //task performs wait for reset to be 1
	fork
		begin
   		 fork
   		   address_phase(); //task to drive address and control signals
   		   data_phase();    //task to drive the wdata signal
   		 join
	    end
		begin
		 @(negedge vif.HRESETn or negedge vif.HRESETns);   //check reset low
		end
	join_any
	disable fork;
	reset_low();    //at reset low all drops
	end
  endtask


  task address_phase();
    forever begin
      if(!vif.HRESETn && !vif.HRESETns) begin    //Reset = 0
        `DRIVE_IF_S.HREADYOUT <= 1;
		`DRIVE_IF_S.HRESP <= 0;
      end
      else begin
        @(`DRIVE_IF_S);  //change in clocking block
		if (`DRIVE_IF_S.HTRANS == IDLE || `DRIVE_IF_S.HTRANS == BUSY) begin
			`DRIVE_IF_S.HREADYOUT <= 1'b1;        //HReadyout is 1
        	`DRIVE_IF_S.HRESP <= 1'b0;   //Response is okay
		end
        if (`DRIVE_IF_S.HTRANS == NONSEQ || `DRIVE_IF_S.HTRANS == SEQ) begin   //if Transfer type is nonseq and seq
          addr_q.push_back(`DRIVE_IF_S.HADDR);   //the address get from interface pushed in addr queue
          `uvm_info("SLAVE_DRIVER", $sformatf("Address = %0h, write = %0b", `DRIVE_IF_S.HADDR,  `DRIVE_IF_S.HWRITE), UVM_NONE);

		if (`DRIVE_IF_S.HADDR > 32'h0555_FFFF) begin
    	  `uvm_info("SLAVE_DRIVER","Invalid address detected, Generating ERROR response",UVM_NONE);
   		  error_resp = 1;
		end
		else begin
		  error_resp = 0;
		end
        done.put(1);   //Once signal drives at interface, semphone put a key so that driver get the key and this two phase work as pipeline    
        end
      end
    end
  endtask
  
  task data_phase();
    forever begin
      done.get(1);       //once get the key it start the data phase for driving the HWDATA 

      if(!vif.HRESETn && !vif.HRESETns) begin     //Reset = 0
        `DRIVE_IF_S.HRDATA <= 0; 
      end
      else begin
		if (error_resp) begin
		  error_response()
		end
        else if (`DRIVE_IF_S.HWRITE && addr_q.size() > 0) begin    //Write = 1 and address queue > 0
           bytes = 1 << `DRIVE_IF_S.HSIZE;     //bytes for storing the data in little endian form acc. to Hsize 
           @(`DRIVE_IF_S);    //change in clocking block
           current_addr = addr_q.pop_front();  //pop the address from queue and assign to current address for sync with data
           for (int i = 0; i < bytes; i++) begin   //loop for storing the data acc. to HSIZE 
               int byte_lane = (current_addr + i) % (DATA_WIDTH/8);    //which byte lane for data storing according to unaligned address 
			   if (`DRIVE_IF_S.HWSTRB[byte_lane]) begin       // Check write strobe
                   mem[current_addr + i] =  `DRIVE_IF_S.HWDATA[8*byte_lane +: 8]; //logic for storing data in little endian
                   `uvm_info("SLAVE_DRV_MEM", $sformatf( "mem[%0h + %0d] = %h", current_addr, i, `DRIVE_IF_S.HWDATA[8*byte_lane +:8]), UVM_NONE);
			   end
           end
        end

        else if (!`DRIVE_IF_S.HWRITE && addr_q.size() > 0) begin  //if write = 0 and address queue > 0
           //while(!vif.HREADYOUT) begin //Hreadyout is 0 -> insert the wait cycles
           //    @(`DRIVE_IF_S);
           //end
           bytes = 1 << `DRIVE_IF_S.HSIZE;  //retrieve the data from memory according to HSIZE
           current_addr = addr_q.pop_front(); //pop the address from queue and assign to current address
           for (int i = 0; i < bytes; i++) begin //loop for retrieving the data acc. to hsize
               int byte_lane = (current_addr + i) % (DATA_WIDTH/8);   
               //if(mem.exists(current_addr+i)) begin  //data exists on addr?
       	          `DRIVE_IF_S.HRDATA[8*byte_lane +: 8] <= mem[current_addr + i]; //logic for retrieving in little endian
                  `uvm_info("SLAVE_DRV_MEM", $sformatf("READ: mem[%0h + %0d] = %h", current_addr, i, mem[current_addr + i]), UVM_NONE);
               //end
           end
        end
      end
    end
  endtask
  
  task wait_for_reset();
    wait(vif.HRESETn && vif.HRESETns);    //wait for reset = 1
  endtask
  
  task init(); //initialize the signals
    `DRIVE_IF_S.HREADYOUT <= 1;
    `DRIVE_IF_S.HRDATA <= 0; 
    `DRIVE_IF_S.HRESP <= 0;
  endtask

  task reset_low();   //flush while reset low
    `DRIVE_IF_S.HREADYOUT <= 1;
    `DRIVE_IF_S.HRDATA <= 0; 
    `DRIVE_IF_S.HRESP <= 0;
	if (!vif.HRESETn) begin    //Hard reset low the memory flushes
		mem.delete();	
	end
	addr_q.delete();
	current_addr = 0;
  endtask

  task error_response();
  
      // First ERROR cycle
      `DRIVE_IF_S.HRESP     <= 1'b1;
      `DRIVE_IF_S.HREADYOUT <= 1'b0;
  
      @(`DRIVE_IF_S);
  
      // Second ERROR cycle
      `DRIVE_IF_S.HRESP     <= 1'b1;
      `DRIVE_IF_S.HREADYOUT <= 1'b1;
  
      @(`DRIVE_IF_S);
  
      // Return to normal response
      `DRIVE_IF_S.HRESP     <= 1'b0;
      `DRIVE_IF_S.HREADYOUT <= 1'b1;
  
  endtask

endclass

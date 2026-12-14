  ////File Name: ahb_s_monitor.sv
  ////Author Name: Dhruv Lalpurwala
  ////Propetier Name: ASICraft Technologies LLP
  ////Description: This slave monitor samples the interface signals,
  //// and broadcast via analysis port
  /////////////////////////////////////////////////////


`define MON_IF_S vif.ahb_s_monitor_cb

////Callback for error inject
class monitor_cb extends uvm_callback;
	`uvm_object_utils(monitor_cb)

	function new(string name = "monitor_cb");
		super.new(name);
	endfunction

	virtual function void post_sample (ahb_seq_item tr);
	endfunction
endclass

class ahb_s_monitor extends uvm_monitor;
  `uvm_component_utils(ahb_s_monitor)
  
  virtual ahb_if vif;        //interface handle
  semaphore done = new(0); //semaphore for handling the pipeline

  `uvm_register_cb(ahb_s_monitor, monitor_cb)

  uvm_analysis_port #(ahb_seq_item) ahb_s_item_port;    //analysis port for broadcasting
  ahb_seq_item  data_q [$], addr_q [$];                  //queue for storing the pipelined address and data which helps to sync
  ahb_seq_item reset_item;                              //reset_item for sending reset 0 while reset low to scoreboard
  
  function new(string name = "ahb_m_monitor", uvm_component parent = null);
    super.new(name, parent);
    ahb_s_item_port = new("ahb_s_item_port", this);          //analysis port new constructor
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual ahb_if)::get(this, "*", "vif", vif))  //get the interface
      `uvm_fatal("NO_VIF",{"virtual interface must be set for: ",get_full_name(),".vif"});
  endfunction

  task run_phase(uvm_phase phase);
	forever begin
    wait_for_reset(); //task performs wait for reset to be 1
	fork
		begin
   		 fork
   		   address_phase(); //task to drive address and control signals
   		   data_phase();    //task to drive the wdata signal
		   monitor();       //task to sync address and data
   		 join
	    end
		begin
		   @(negedge vif.HRESETn or negedge vif.HRESETns);  //check reset low
		end
	join_any
	disable fork;
    reset_low();
	end
  endtask

  task address_phase();
    ahb_seq_item  addr_item;   //address and control signals reconstruction
    forever begin
	@(`MON_IF_S);     //change in clocking block
        addr_item = ahb_seq_item :: type_id ::create("addr_item"); //addr_item create
	if (vif.HRESETn && vif.HRESETns && `MON_IF_S.HREADYOUT && (`MON_IF_S.HTRANS == NONSEQ || `MON_IF_S.HTRANS == SEQ)) begin  //Reset = 1, readyout = 1 and transfer type = nonseq and seq
          //sampling the address and control signals and assign to addr_item
          addr_item.HWRITE = `MON_IF_S.HWRITE;
          addr_item.HADDR = `MON_IF_S.HADDR;
          addr_item.HTRANS = transfer_type'(`MON_IF_S.HTRANS);
          addr_item.HSIZE = transfer_size'(`MON_IF_S.HSIZE);
          addr_item.HBURST = burst_operation'(`MON_IF_S.HBURST);
          `uvm_info("SLAVE_MON", $sformatf("Address = %0h , write = %0b",`MON_IF_S.HADDR, `MON_IF_S.HWRITE), UVM_NONE);
 	      addr_q.push_back(addr_item); //push the addr_item in addr queue
          done.put(1);  //semphone put a key so that driver get the key and this two phase work as pipeline
        end
    end
  endtask

  task data_phase();
    ahb_seq_item  data_item;   //data reconstruction
    forever begin
        done.get(1);    //get a key, data phase starts
        //@(`MON_IF_S);   //change in clocking blocks
        data_item = ahb_seq_item :: type_id ::create("data_item"); //data_item create    
		do begin
      		@(`MON_IF_M);

      // Check for Cycle 1 of ERROR response (or any wait state)
      		if (`MON_IF_M.HRESP == 1'b1 && `MON_IF_M.HREADYOUT == 1'b0) begin
        		`uvm_info("M_MON_ERR", "ERROR Cycle 1 detected: HRESP=1, HREADYOUT=0", UVM_NONE)
      		end

    	end while (`MON_IF_M.HREADYOUT == 1'b0); // Stay in data phase if slave is not ready

             data_item.HWDATA.push_back(`MON_IF_S.HWDATA); //assign hwdata from interface to data item
             //`uvm_info("Master Mon Write", $sformatf("WData = %0h", `MON_IF_S.HWDATA), UVM_NONE);
             data_item.HRDATA = `MON_IF_S.HRDATA;    //assign hrdata from interface to data item
             //`uvm_info("Master Mon Read", $sformatf("RData = %0h", `MON_IF_S.HRDATA), UVM_NONE);
             data_item.HWSTRB.push_back(`MON_IF_S.HWSTRB);
	         data_item.HREADYOUT = `MON_IF_S.HREADYOUT;
	         data_item.HRESP = `MON_IF_S.HRESP;

	  		 data_q.push_back(data_item);       //push the data_item in data_queue
    end
  endtask

  task monitor();
     forever begin
        ahb_seq_item  temp_data_item, temp_addr_item, mon_item;  //store addr_item and data_item to there temp_item and then assign to mon_item
        wait (data_q.size() > 0);  //wait until data queue > 0
          temp_data_item = ahb_seq_item :: type_id ::create("temp_data_item");   //temp_data_item create
          temp_addr_item = ahb_seq_item :: type_id ::create("temp_addr_item");   //temp_addr_item create
             temp_data_item = data_q.pop_front();     //pop data_item from data_q and assign to temp_data_item
             temp_addr_item = addr_q.pop_front();     //pop addr_item from addr_q and assign to temp_addr_item
             
          mon_item = ahb_seq_item :: type_id ::create("mon_item");    //mon_item create
             //assign the temp_addr_item and temp_data_item to mon_item, addr and data sync properly
             mon_item.HADDR = temp_addr_item.HADDR;
             mon_item.HWRITE = temp_addr_item.HWRITE;
             mon_item.HTRANS = temp_addr_item.HTRANS;
             mon_item.HSIZE = temp_addr_item.HSIZE;
             mon_item.HBURST = temp_addr_item.HBURST;
             mon_item.HWSTRB = temp_data_item.HWSTRB;
	         mon_item.HREADYOUT = temp_data_item.HREADYOUT;
	         mon_item.HRESP = temp_data_item.HRESP;
          if(temp_addr_item.HWRITE) begin   //HWRITE == 1
             mon_item.HWDATA = temp_data_item.HWDATA;
             `uvm_info("S_MON_WRITE", $sformatf("WData = %0p", temp_data_item.HWDATA), UVM_NONE);
          end
          else begin
             mon_item.HRDATA = temp_data_item.HRDATA;
             `uvm_info("S_MON_READ", $sformatf("RData = %0p", temp_data_item.HRDATA), UVM_NONE);
          end
             `uvm_info("S_MON_SAMPLE", $sformatf("Addr = %0p, WData = %0p", temp_addr_item.HADDR, temp_data_item.HWDATA), UVM_NONE);

			 `uvm_do_callbacks(ahb_s_monitor, monitor_cb, post_sample(mon_item))

             ahb_s_item_port.write(mon_item);     //write the mon_item to analysis port
             `uvm_info("S_MON", "Write Done", UVM_NONE);
     end
  endtask

  task wait_for_reset();
    wait (vif.HRESETn && vif.HRESETns);   //wait reset == 1
  endtask

  task reset_low();
    addr_q.delete();
    data_q.delete();
    reset_item = ahb_seq_item :: type_id ::create("reset_item");    //reset_item create
		reset_item.reset_h = 0;       //reset low -> hard reset is 0
		reset_item.reset_s =0;        //reset low -> soft reset is 0
		reset_item.HREADYOUT = 1;
		reset_item.HRESP = 0;
		ahb_s_item_port.write(reset_item);  //write reset item
  endtask

endclass

////Error inject
class corrupt_hrdata extends monitor_cb;
	`uvm_object_utils(corrupt_hrdata)

	function new(string name = "corrupt_hrdata");
		super.new(name);
	endfunction

	virtual function void post_sample(ahb_seq_item tr);
		if(!tr.HWRITE) begin
			tr.HRDATA = 32'h5555_5555;
		end
	endfunction
endclass

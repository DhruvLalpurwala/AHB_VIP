  ////file name: ahb_scoreboard.sv
  ////author name: dhruv lalpurwala
  ////propetier name: asicraft technologies llp
  ////description: this scoreboard get the address, control signals and data from
  ////master monitor and slave monitor, compare it with expected and actual data 
  /////////////////////////////////////////////////////

`uvm_analysis_imp_decl(_ahb_m_item_port)   //analysis imp for master port declaration
`uvm_analysis_imp_decl(_ahb_s_item_port)  //analysis imp for slave port declaration

class ahb_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(ahb_scoreboard)
  
   uvm_analysis_imp_ahb_m_item_port #(ahb_seq_item, ahb_scoreboard) m_imp;
   uvm_analysis_imp_ahb_s_item_port #(ahb_seq_item, ahb_scoreboard) s_imp;
  
  ahb_seq_item m_queue[$];
  ahb_seq_item s_queue[$];
  
//   Reference memory
  logic [7:0] sco_mem [bit [1023:0]];
  
  int match_count, mismatch_count;   
  
  function new(string name = "ahb_scoreboard", uvm_component parent);
    super.new(name, parent);
    m_imp = new("m_imp", this);  //master instance create
    s_imp = new("s_imp", this);  //slave instance create
  endfunction

  function void write_ahb_m_item_port(ahb_seq_item m_tx);
    if(!m_tx.reset_h && !m_tx.reset_s) begin         //if both reset low m_queue delete
	  m_queue.delete();
	end
	if (!m_tx.reset_h) begin     //if hard reset low
	  sco_mem.delete();          //ref memory delete
    end
	else
    	m_queue.push_back(m_tx);    //push the transaction from master monitor to m queue
  endfunction
  
  function void write_ahb_s_item_port(ahb_seq_item s_tx);
    if(!s_tx.reset_h && !s_tx.reset_s) begin   //if both reset low s_queue delete
	  s_queue.delete();
	end
	else
    	s_queue.push_back(s_tx);
  endfunction
  
  task run_phase(uvm_phase phase);
  forever begin

    ahb_seq_item ahb_m_req;
    ahb_seq_item ahb_s_req;

    // Wait until both monitors provide a transaction
    wait (m_queue.size() > 0 && s_queue.size() > 0);

    ahb_m_req = m_queue.pop_front();
    ahb_s_req = s_queue.pop_front();

    `uvm_info("SCOB", $sformatf("MASTER: ADDR=%0h HWRITE=%0b HTRANS=%0b HWDATA=%0p | SLAVE: ADDR=%0h HWRITE=%0b HTRANS=%0b HWDATA=%0p HRDATA=%0h",
      		 ahb_m_req.HADDR, ahb_m_req.HWRITE, ahb_m_req.HTRANS, ahb_m_req.HWDATA,
      	 	 ahb_s_req.HADDR, ahb_s_req.HWRITE, ahb_s_req.HTRANS, ahb_s_req.HWDATA, ahb_s_req.HRDATA),UVM_MEDIUM)

    // Compare address
    if (ahb_m_req.HADDR !== ahb_s_req.HADDR) begin
      mismatch_count++;
      `uvm_error("SCB_ADDR", $sformatf("Address mismatch: Master=%0h Slave=%0h",ahb_m_req.HADDR, ahb_s_req.HADDR))
    end

    //  Compare read/write control
    else if (ahb_m_req.HWRITE !== ahb_s_req.HWRITE) begin
      mismatch_count++;
      `uvm_error("SCB_HWRITE", $sformatf("HWRITE mismatch: Master=%0b Slave=%0b", ahb_m_req.HWRITE, ahb_s_req.HWRITE))
    end

    //  Compare transfer type
    else if (ahb_m_req.HTRANS !== ahb_s_req.HTRANS) begin
      mismatch_count++;
      `uvm_error("SCB_HTRANS", $sformatf("HTRANS mismatch: Master=%0b Slave=%0b", ahb_m_req.HTRANS, ahb_s_req.HTRANS))
    end

    else begin

      // Write transaction
      if (ahb_m_req.HWRITE) begin

        if (ahb_m_req.HWDATA[0] !== ahb_s_req.HWDATA[0]) begin
          mismatch_count++;
          `uvm_error("SCB_WDATA",$sformatf("Write data mismatch at ADDR=%0h: Master=%0h Slave=%0h", ahb_m_req.HADDR, ahb_m_req.HWDATA[0], ahb_s_req.HWDATA[0]))
        end
        else begin
          for (int i = 0; i < (1 << ahb_m_req.HSIZE); i++) begin
             int byte_lane = (ahb_m_req.HADDR + i) % (DATA_WIDTH/8);     
	     	 if (ahb_m_req.HWSTRB[0][byte_lane]) begin       // Check write strobe
         	 	sco_mem[ahb_m_req.HADDR + i] = ahb_m_req.HWDATA[0][8*byte_lane +: 8];
             end
          end
         	 match_count++;
         	 `uvm_info("SCB_WRITE", $sformatf("WRITE MATCH: ADDR=%0h DATA=%0h", ahb_m_req.HADDR, ahb_m_req.HWDATA[0]), UVM_MEDIUM)
        end
      end

      // Read transaction
      else begin
        //if(sco_mem.exists(ahb_m_req.HADDR)) begin
          for (int i = 0; i < (1 << ahb_m_req.HSIZE); i++) begin
           if(sco_mem.exists(ahb_m_req.HADDR+i)) begin    //address exists in scoreboard memory?
                 int byte_lane = (ahb_m_req.HADDR + i) % (DATA_WIDTH/8);   
            if (sco_mem[ahb_m_req.HADDR + i] === ahb_s_req.HRDATA[8*byte_lane +: 8]) begin
              match_count++;
              `uvm_info("SCB_READ", $sformatf("READ MATCH: ADDR=%0h EXPECTED=%0h ACTUAL=%0h", ahb_m_req.HADDR+i, sco_mem[ahb_m_req.HADDR+i], ahb_s_req.HRDATA[8*byte_lane +: 8]), UVM_MEDIUM)
            end
            else begin
              mismatch_count++;
              `uvm_info("SCB_READ", $sformatf("READ MISMATCH: ADDR=%0h EXPECTED=%0h ACTUAL=%0h", ahb_m_req.HADDR+i, sco_mem[ahb_m_req.HADDR+i], ahb_s_req.HRDATA[8*byte_lane +: 8]), UVM_MEDIUM)
            end
           end
          end
      end
    end
  end
endtask
        
  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info(get_type_name(), $sformatf("Total Matches: %0d", match_count), UVM_LOW)
    `uvm_info(get_type_name(), $sformatf("Total Mismatches: %0d", mismatch_count), UVM_LOW)
    
    if (mismatch_count > 0) begin
      `uvm_error(get_type_name(), "Protocol verification FAILED with mismatches!")
    end else begin
      `uvm_info(get_type_name(), "Protocol verification PASSED!", UVM_LOW)
    end
  endfunction

endclass

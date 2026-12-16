  ////file name: ahb_m_sequence.sv
  ////author name: dhruv lalpurwala
  ////propetier name: asicraft technologies llp
  ////description: this file consists of different sequence which is inherit 
  //// from base sequence for different test cases
  /////////////////////////////////////////////////////

               //normal sequence ////
class ahb_m_sequence extends uvm_sequence#(ahb_seq_item);
    ahb_seq_item req;
    `uvm_object_utils(ahb_m_sequence)
    int NO_OF_TRANS;
    int BURST_OP, SIZE;
    bit WRITE;
    bit[ADDR_WIDTH-1 :0] ADDR_L;

	bit [ADDR_WIDTH-1:0] addr;
	bit [DATA_WIDTH-1:0] wdata[$];
	bit [2:0] size;
	bit write;
	bit [2:0] burst;

    function new(string name = "ahb_m_sequence");
      super.new(name);
      if ($value$plusargs("NO_OF_TRANS=%d", NO_OF_TRANS)) begin
        `uvm_info("SEQ", $sformatf("Found NO_OF_TRANS: %0d", NO_OF_TRANS), UVM_NONE)
      end
      if ($value$plusargs("WRITE=%b", WRITE)) begin
        `uvm_info("SEQ", $sformatf("Found WRITE: %b", WRITE), UVM_NONE)
      end
      if ($value$plusargs("BURST_OPERATION=%d",BURST_OP)) begin
        `uvm_info("SEQ", $sformatf("Found BURST_OP: %0d", BURST_OP), UVM_NONE)
      end   
      if ($value$plusargs("TRANSFER_SIZE=%d", SIZE)) begin
        `uvm_info("SEQ", $sformatf("Found SIZE: %0d", SIZE), UVM_NONE)
      end 
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      for (int i = 0; i<NO_OF_TRANS; i++) begin
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
          assert(req.randomize with {HBURST == 0;});  /////randomize the sequence items and send it to the driver
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
          req.print();
      finish_item(req); 
      end
    endtask
endclass                 
	       ///////Write -> Read -> Write -> Read////////////////

class ahb_wr_rd extends ahb_m_sequence;
    `uvm_object_utils(ahb_wr_rd)
 
    function new(string name = "ahb_wr_rd");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);

      for (int i = 0; i<NO_OF_TRANS; i++) begin
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
        if(i%2 == 0)begin
          assert(req.randomize with {HWRITE == 1'b1;
				     HBURST == 0;});  /////randomize the sequence items and send it to the driver
          ADDR_L = req.HADDR;
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
          req.print();
          end
        else begin
              assert(req.randomize with {HWRITE == 1'b0; HADDR == ADDR_L; 
                                         HBURST == 0;});
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
          req.print();
        end
        finish_item(req); 
      end
    endtask
endclass

                  //////back to back Write -> Read///////////////////

class ahb_wr_wr_rd extends ahb_m_sequence;
  `uvm_object_utils(ahb_wr_wr_rd)
  
  function new(string name = "ahb_wr_wr_rd");
    super.new(name);
  endfunction
  
  task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
          assert(req.randomize with {HWRITE == 1;
      			   	   	   HBURST == 0;});
          ADDR_L = req.HADDR;
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",0), UVM_NONE);
	  req.print();
      finish_item(req);

      for (int i = 0; i < NO_OF_TRANS-2; i++) begin
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
        	assert(req.randomize with {HWRITE == 1; HADDR == ADDR_L;
      			   	   	   HBURST == 0;});
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i+1), UVM_NONE);
	  req.print();
      finish_item(req);
      end

      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
        	assert(req.randomize with {HWRITE == 0; HADDR == ADDR_L;
      			   	   	   HBURST == 0;});
          `uvm_info("SEQ", "Single Read", UVM_NONE);
	  req.print();
      finish_item(req);
  endtask
  
endclass

                                                        //////Back to Back Write or read on same Address/////////////
class ahb_wr_wr extends ahb_m_sequence ;
    `uvm_object_utils(ahb_wr_wr)

    function new(string name = "ahb_wr_wr");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
        	assert(req.randomize with {HWRITE == WRITE;
      			   	   	   			   HBURST == BURST_OP;});
        ADDR_L = req.HADDR;
          `uvm_info("SEQ", "Sequence Items", UVM_NONE);
	  req.print();
      finish_item(req);

      for (int i = 0; i < NO_OF_TRANS-1; i++) begin
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
        	assert(req.randomize with {HWRITE == WRITE; HADDR == ADDR_L;
      			   	   	   HBURST == BURST_OP;});
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i+1), UVM_NONE);
	  req.print();
      finish_item(req);
      end
    endtask
endclass

                                              ////Multiple reads on preload memory

class ahb_rd extends ahb_m_sequence;
    `uvm_object_utils(ahb_rd)
     
    function new(string name = "ahb_rd");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_LOW);
      for (int i = 0; i<NO_OF_TRANS; i++) begin
       // `uvm_info("SEQ", $sformatf("inside body I = %0d", i), UVM_LOW);
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
          assert(req.randomize with {HWRITE == 1'b0; HADDR inside {[0:1023]};
				                     HBURST == 0;});  /////randomize the sequence items and send it to the driver
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
          req.print();
                                   
      finish_item(req); 
      end
    endtask
endclass

// 
// 							//////Multiple WRITEs or reads//////////
// 
class ahb_wr extends ahb_m_sequence;
    `uvm_object_utils(ahb_wr)
	int no_of_trans;
	bit TRANS;
    
    function new(string name = "ahb_wr");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", $sformatf( "inside body NO_OF_TRANS: %d",NO_OF_TRANS), UVM_NONE);

	  if ($value$plusargs("TRANSFER=%b", TRANS)) begin
        `uvm_info("SEQ", $sformatf("Found TRANSFER: %0b", TRANS), UVM_NONE)
      end

	  if (TRANS == 1) begin
		no_of_trans = NO_OF_TRANS;
	  end
	  else begin
		no_of_trans = $urandom_range(1,1000);
	  end
      for (int i = 0; i<no_of_trans; i++) begin
      req = ahb_seq_item ::type_id::create("req");
      start_item(req);
         assert(req.randomize with {HWRITE == WRITE;
				                    HBURST ==BURST_OP;});  /////randomize the sequence items and send it to the driver
          
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
          req.print();
      finish_item(req); 
      end
    endtask
endclass
// 
//                                                           ////////Wr -> Rd Burst////////////////////
// 
class ahb_burst extends ahb_m_sequence;
    `uvm_object_utils(ahb_burst)

    function new(string name = "ahb_burst");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);

      for (int i = 0; i<NO_OF_TRANS; i++) begin
          req = ahb_seq_item  ::type_id::create("req");
          start_item(req);
	        if(i%2 == 0)begin
	        	assert(req.randomize with {HWRITE == 1'b1;
	      			   	   	   			   HBURST ==BURST_OP;
						                   HSIZE == SIZE;});
		    ADDR_L = req.HADDR;
	        `uvm_info("SEQ", "Sequence Items", UVM_NONE);
		    req.print();  	
	        end
	
		else begin
			assert(req.randomize with {HWRITE == 1'b0; HADDR == ADDR_L;
	      			   	   	   		   HBURST == BURST_OP;
						   			   HSIZE == SIZE;});
	        `uvm_info("SEQ", "Sequence Items", UVM_NONE);
		    req.print();
		end
          finish_item(req);
      end
    endtask
endclass

                                                      //////////BURST////////////

class ahb_burst_wait_state extends ahb_m_sequence ;
    `uvm_object_utils(ahb_burst_wait_state)

    function new(string name = "ahb_burst_wait_state");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
        	assert(req.randomize with {HWRITE == WRITE;
      			   	   	   			   HBURST ==BURST_OP;
					   				   HSIZE == SIZE;});
          `uvm_info("SEQ", "Sequence Items", UVM_NONE);
	      req.print();
      finish_item(req);
    endtask
endclass

                                                      //////////Stress Test////////////

class ahb_stress_test extends ahb_m_sequence ;
    `uvm_object_utils(ahb_stress_test)

    function new(string name = "ahb_stress_test");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      repeat(NO_OF_TRANS) begin
      req = ahb_seq_item ::type_id::create("req");
      start_item(req);
          assert(req.randomize);
          `uvm_info("SEQ", "Sequence Items", UVM_NONE);
	       req.print();
      finish_item(req);
      end
    endtask
endclass
                                                       ////////Unique Address

class ahb_addr extends ahb_m_sequence ;
    `uvm_object_utils(ahb_addr)


    function new(string name = "ahb_addr");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      repeat(NO_OF_TRANS) begin
      req = ahb_seq_item  ::type_id::create("req");
      start_item(req);
      req.ahb_1kb_boundary.constraint_mode(0);
      req.size_aligned_add_boundary.constraint_mode(0);
        	assert(req.randomize with {HADDR inside {32'h0000_0000, 32'h5555_5555, 32'hAAAA_AAAA, 32'hFFFF_FFFF};
					   !(HBURST inside {INCR});});
        `uvm_info("SEQ", "Sequence Items", UVM_NONE);
	    req.print();
      finish_item(req);
      end
    endtask
endclass

                                              ////Aligned Address

class ahb_aligned_addr extends ahb_m_sequence;
    `uvm_object_utils(ahb_aligned_addr)
    
    function new(string name = "ahb_aligned_addr");
      super.new(name);
    endfunction

    task body();
      `uvm_info("SEQ", "Inside Body", UVM_NONE);
      repeat(NO_OF_TRANS) begin
      req = ahb_seq_item ::type_id::create("req");
      start_item(req);
      req.size_aligned_add_boundary.constraint_mode(0);
         	assert(req.randomize with {HBURST == BURST_OP;});
          `uvm_info("SEQ", "Sequence Items", UVM_NONE);
	      req.print();
      finish_item(req);
      end
    endtask
endclass

													/////1KB Address Boundary cross 

class ahb_boundary extends ahb_m_sequence;
    `uvm_object_utils(ahb_boundary)
    
    function new(string name = "ahb_boundary");
      super.new(name);
    endfunction

    task body();
      `uvm_info("SEQ", "Inside Body", UVM_NONE);
      req = ahb_seq_item ::type_id::create("req");
      start_item(req);
      req.ahb_1kb_boundary.constraint_mode(0);
        	if (!(req.randomize with {HADDR inside {['d1012:'d1020]} ;
      			   	   	   HBURST ==BURST_OP; HSIZE == 2;})) begin
                `uvm_fatal("RND_FAIL", "Inline function randomization failed!")
                end
          `uvm_info("SEQ", "Sequence Items", UVM_NONE);
	      req.print();
      finish_item(req);
    endtask
endclass


					//////////Write Strobe////////////////
               
class ahb_strb extends ahb_m_sequence;
    `uvm_object_utils(ahb_strb)
     
    function new(string name = "ahb_strb");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);

      for (int i = 0; i<NO_OF_TRANS; i++) begin
      req = ahb_seq_item  ::type_id::create("req");
      req.write_strobe.constraint_mode(0);
      start_item(req);
        if(i%2 == 0)begin
          assert(req.randomize with {HWRITE == 1'b1;
				     HBURST == BURST_OP;
 				    foreach (HWSTRB[i]) {
       					 HWSTRB[i] inside {[0:15]};
					 HWSTRB[i] dist {0:=5, 15:=5, [1:14]:/90};
					}

				   });  /////randomize the sequence items and send it to the driver
          ADDR_L = req.HADDR;
          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
          req.print();
          end
        else begin
              assert(req.randomize with {HWRITE == 1'b0; HADDR == ADDR_L; 
                                         HBURST == BURST_OP;});  /////randomize the sequence items and send it to the driver
         `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
              req.print();
        end
        finish_item(req); 
      end
    endtask
endclass

					////Slave full memory write -> Read
class ahb_full_mem_wr_rd extends ahb_m_sequence;
  `uvm_object_utils(ahb_full_mem_wr_rd)
  
  function new(string name = "ahb_full_mem_wr_rd");
    super.new(name);
  endfunction
  
  task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      for (int i = 0; i < 1024; i++) begin
         req = ahb_seq_item  ::type_id::create("req");
     	 start_item(req);
     	   	assert(req.randomize with {HWRITE == 1; HADDR == i;
     	 			   	   			   HBURST == 0;});
     	    `uvm_info("SEQ", "Write Tx", UVM_NONE);
            `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
     	    req.print();
     	 finish_item(req);
      end

      for (int i = 0; i < NO_OF_TRANS; i++) begin
         req = ahb_seq_item  ::type_id::create("req");
     	 start_item(req);
     	   	assert(req.randomize with {HWRITE == 0; HADDR == i;
     	 			   	   			   HBURST == 0;});
     	    `uvm_info("SEQ", "Read Tx", UVM_NONE);
            `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
     	    req.print();
     	 finish_item(req);
      end
  endtask
  
endclass

                               ///////Same address Write Read, WR=1 Address store in queue -> WR=0 used the address stored in queue

class ahb_wr_rd_addr_q extends ahb_m_sequence;
  `uvm_object_utils(ahb_wr_rd_addr_q)

  bit [ADDR_WIDTH-1:0] addr_q [$];
  
  function new(string name = "ahb_wr_rd_addr_q");
    super.new(name);
  endfunction
  
  task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      for (int i = 0; i < NO_OF_TRANS; i++) begin
         req = ahb_seq_item::type_id::create("req");
     	 start_item(req);
     	   	assert(req.randomize with {HWRITE == 1;
     	 			   	   			   HBURST == 0;});
			addr_q.push_back(req.HADDR);
	          `uvm_info("QUEUE_PRINT", $sformatf("Queue contents: %p", addr_q), UVM_LOW)
     	    `uvm_info("SEQ", "Write Tx", UVM_NONE);
            `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
     	    req.print();
     	 finish_item(req);
      end

      for (int i = 0; i < NO_OF_TRANS; i++) begin
		 ADDR_L = addr_q.pop_front();
         req = ahb_seq_item::type_id::create("req");
     	 start_item(req);
     	   	assert(req.randomize with {HWRITE == 0; HADDR == ADDR_L;
     	 			   	   			   HBURST == 0;});
     	     `uvm_info("SEQ", "Read Tx", UVM_NONE);
           `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
     	   req.print();
     	 finish_item(req);
      end
  endtask
  
endclass


                                   ////Scoreboard failure
//class ahb_sco_fail extends ahb_m_sequence;
//    `uvm_object_utils(ahb_sco_fail)
// 
//    function new(string name = "ahb_sco_fail");
//      super.new(name);
//    endfunction
// 
//    task body();
//      `uvm_info("SEQ", "inside body", UVM_NONE);
//
//      for (int i = 0; i<2; i++) begin
//      req = ahb_seq_item  ::type_id::create("req");
//      start_item(req);
//        if(i%2 == 0)begin
//      	  req.size_aligned_add_boundary.constraint_mode(0);
//          req.ahb_1kb_boundary.constraint_mode(0);
//          assert(req.randomize with {HWRITE == 1'b1; HADDR == 32'hFFFF_FFFF;
//				     HBURST == 0; HSIZE == 2;});  /////randomize the sequence items and send it to the driver
//          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
//          req.print();
//          end
//        else begin
//      	  req.size_aligned_add_boundary.constraint_mode(0);
//      	  req.ahb_1kb_boundary.constraint_mode(0);
//          assert(req.randomize with {HWRITE == 1'b0; HADDR == 32'hFFFF_FFFF; 
//                                         HBURST == 0; HSIZE == 2;});
//          `uvm_info("SEQ", $sformatf( "Seq transaction: %0d",i), UVM_NONE);
//          req.print();
//        end
//        finish_item(req); 
//      end
//    endtask
//endclass


								/////Invalid Address
class ahb_invalid_addr extends ahb_m_sequence ;
    `uvm_object_utils(ahb_invalid_addr)

    function new(string name = "ahb_invalid_addr");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      for(int i = 0; i < NO_OF_TRANS; i++) begin 
      req = ahb_seq_item::type_id::create("req");
      start_item(req);
	  if (i == 5) begin
      		req.size_aligned_add_boundary.constraint_mode(0);
        	assert(req.randomize with {HADDR == 32'h5555_FFFF;
					   				   HBURST == 0; HWRITE == 1;});
        `uvm_info("SEQ", "Sequence Items", UVM_NONE);
	    req.print();
	  end
	  else begin
      		req.size_aligned_add_boundary.constraint_mode(0);
        	assert(req.randomize with {HBURST == 0; HWRITE == 1;});
        `uvm_info("SEQ", "Sequence Items", UVM_NONE);
		req.print();
	  end
      finish_item(req);
      end
    endtask
endclass


										///Write and read task from test
class ahb_task_test extends ahb_m_sequence ;
    `uvm_object_utils(ahb_task_test)

	//bit [ADDR_WIDTH-1:0] addr;
	//bit [DATA_WIDTH-1:0] wdata;
	//bit [2:0] size;
	//bit write;

    function new(string name = "ahb_task_test");
      super.new(name);
    endfunction
 
    task body();
      `uvm_info("SEQ", "inside body", UVM_NONE);
      req = ahb_seq_item::type_id::create("req");
      start_item(req);
      		req.size_aligned_add_boundary.constraint_mode(0);
        	assert(req.randomize with {HADDR == addr; HSIZE == size; 
									   foreach(HWDATA[i]){
									   HWDATA[i] == wdata[i]}; HWRITE == write;
									   HBURST == burst;});
        `uvm_info("SEQ", "Sequence Items", UVM_NONE);
	    req.print();
      finish_item(req);
    endtask
endclass


										///Data Pattern

typedef enum bit [2:0] {WALKING_ZERO, WALKING_ONE, ALL_ZEROS, ALL_ONES, RANDOM_DATA} data_pattern;

class ahb_data_pattern extends ahb_m_sequence;
  `uvm_object_utils(ahb_data_pattern)

  rand data_pattern pattern;

  bit [DATA_WIDTH-1:0] walk_one = 32'h0000_0001;
  bit [DATA_WIDTH-1:0] walk_zero = 32'hFFFF_FFFE;

  function new(string name = "ahb_data_pattern");
    super.new(name);
  endfunction

  task body();
	repeat(NO_OF_TRANS) begin
	`uvm_info("SEQ", $sformatf( "Pattern: %0b",pattern), UVM_NONE);
	  //walk_one = 32'h0000_0001;
	  //walk_zero = 32'hFFFF_FFFE;
      `uvm_info("SEQ", $sformatf( "Pattern: %0b",pattern), UVM_NONE);
      req = ahb_seq_item::type_id::create("req");
      start_item(req);

      assert (req.randomize() with {HWRITE == 1'b1; HBURST == BURST_OP;
        foreach (HWDATA[i]) {
          if (pattern == ALL_ZEROS)    
			HWDATA[i] == 32'h0000_0000;
          if (pattern == ALL_ONES)     
			HWDATA[i] == 32'hFFFF_FFFF;
		  if (pattern == WALKING_ONE)  
            HWDATA[i] == walk_one << i;
          if (pattern == WALKING_ZERO) 
            HWDATA[i] == ~walk_one << i;
        }
      });
        walk_one  = {walk_one[30:0], walk_one[31]};
        walk_zero = {walk_zero[30:0], walk_zero[31]};
        `uvm_info("SEQ", "Sequence Items", UVM_NONE);
		req.print();
      finish_item(req);
	end
  endtask
endclass

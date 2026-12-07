class ahb_err_demoter extends uvm_report_catcher;
	`uvm_object_utils(ahb_err_demoter)

	function new(string name="ahb_err_demoter");
		super.new(name);
	endfunction

	function action_e catch();
		if(get_severity() == UVM_ERROR)
		  set_severity(UVM_WARNING);
		  //set_message({get_message(), " Demoted by catcher "});
		return THROW;
	endfunction
endclass

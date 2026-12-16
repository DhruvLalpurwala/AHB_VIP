SEED ?= $(shell bash -c 'echo $$RANDOM')
CURRENT_TIME := $(shell date "+%H_%M")
DATE := $(shell date "+%Y%m%d")
BASE_SEQ ?= ahb_m_sequence
SEQ ?= ahb_m_sequence
WAVE ?= 0
MEM_FILE := memory_data.txt
NO_OF_TRANS ?= 20
PRELOAD_MEM ?= 0
WRITE ?= 1
BURST_OP ?= 0
SIZE ?= 2
VERBOSITY ?= UVM_MEDIUM
TRANS ?= 0
DISABLE_ASSERTIONS ?= 0
RESET ?= 0
SCOREBOARD_EN ?= 1
TEST_NAME ?= ahb_test
COV ?= 0
ACTUAL_SEED := $(SEED)

ARGS = $(OVERRIDE) \
       +NO_OF_TRANS=$(NO_OF_TRANS) \
       $(PLUSARG) \
       +WRITE=$(WRITE) \
       +BURST_OPERATION=$(BURST_OP) \
       +TRANSFER_SIZE=$(SIZE) \
       +UVM_VERBOSITY=$(VERBOSITY) \
	   +TRANSFER=$(TRANS) \
	   $(ASSERTION) \
	   +RESET_INSERT=$(RESET) \
	   +SCOREBOARD_ENABLE=$(SCOREBOARD_EN) \
	   +UVM_TESTNAME=$(TEST_NAME)

ifeq ($(PRELOAD_MEM),1)
   	PLUSARG = +MEM_INIT_FILE=$(MEM_FILE)
endif

ifneq ($(SEQ),$(BASE_SEQ))
    OVERRIDE += +uvm_set_type_override=$(BASE_SEQ),$(SEQ)
endif

ifeq ($(DISABLE_ASSERTIONS),1)
	ASSERTION += +DISABLE_ASSERTIONS=1
endif



REG_CMD := reg_cmd.txt


 
INC = \
+incdir+../Common/Global_Package \
+incdir+../Common/Package \
+incdir+../Common/HVL_TOP

SRC = \
../Common/Global_Package/ahb_global_pkg.sv \
../Common/Package/ahb_pkg.sv \
../Common/HVL_TOP/ahb_tb.sv
 
TB_TOP= tb

database:
	@mkdir -p regression_database
	@mkdir -p cover_database

comp:
	@mkdir -p log
	@echo "//===comp_target called===//"
	@echo "//===Compilation Starts===/"
	vsimsa -l $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_comp.log -do "\
		vlib work;\
		vmap work work;\
		vlog -sv -dbg -mfcu -uvmver 1800.2-2020 $(INC) $(SRC);\
		quit;\
	"		
	@echo "//===Compilation Completed===//"
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_comp.log log
  
sim:comp
	@mkdir -p wave
	@echo "//===Simulation Starts===//"
	vsimsa -l $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_sim.log -do "\
		vsim -sv_seed $(ACTUAL_SEED) +access+rw $(ARGS) work.$(TB_TOP);\
		if {$(WAVE)==1} {vcd add wave -r sim:/$(TB_TOP)/*};\
		run -all;\
		quit;\
	" 
	@echo "//===Simulation Ended===//"
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_sim.log log

run:
	@echo "//===Simulation Starts===//"
	@mkdir -p regression_log
	@echo "$(REG_COMMAND)" > regression_log/$(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_command.txt
	vsimsa -l $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_sim.log -do "\
		vsim -sv_seed $(ACTUAL_SEED) +access+r $(ARGS) +traceassert -advdataflow \
		$(if $(filter 1,$(COV)),-acdb -acdb_cov sbecfatm,) work.$(TB_TOP);\
		view assert;\
		if {$(WAVE)==1} {vcd file $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME).vcd; vcd add wave -r sim:/$(TB_TOP)/*};\
		run -all;\
		$(if $(filter 1,$(COV)),acdb save -o $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME).acdb; acdb report -html -db $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME).acdb -o $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov.html;,)\
		quit;\
	"
	@echo "//===Simulation Ended===//"
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_sim.log regression_log/

ifeq ($(COV),1)
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME).acdb $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov_files
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov.html $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov_files
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov_files cover_files
endif

ifeq ($(WAVE),1)
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME).vcd waves
endif


clean:
	@rm -rf *.log log work wave cover_files regression_log

print:
	@echo "//===UVM Simulation Config===//"
	@echo "Seq Name: $(SEQ)"
	@echo "Command: vsim -sv_seed $(ACTUAL_SEED) +access+r $(ARGS) work.$(TB_TOP)"

full_simulation:sim print

regression:comp
	@rm -rf cover_files/*cov_files
	@mkdir -p regression_log
	@mkdir -p cover_files
	@mkdir -p failed_analysis
	@mkdir -p waves
	@echo "//===Regression Started===//"
	@while IFS= read -r cmd || [ -n "$$cmd" ]; do \
		[ -z "$$cmd" ] && continue; \
		echo ""; \
		echo "Executing: $$cmd"; \
		eval "$$cmd REG_COMMAND='$$cmd'"; \
		status=$$?; \
		echo "Exit status: $$status"; \
	done < $(REG_CMD)
	@make report
	@mkdir -p regression_database/regression_log_$(CURRENT_TIME)
	@mv regression_log regression_database/regression_log_$(CURRENT_TIME)/
	@mv failed_analysis regression_database/regression_log_$(CURRENT_TIME)/
	@echo "//===Regression Ended===//"

report:
	@echo "//===Regression Report===//"
	@mkdir -p failed_analysis
	@> failed_analysis/failed_err_sig.txt
	@pass=0; fail=0; total=0; \
	for log in regression_log/*_sim.log; do \
		[ -f "$$log" ] || continue; \
		total=$$((total + 1)); \
		if grep -q "UVM_ERROR :    0" "$$log" && \
		   grep -q "UVM_FATAL :    0" "$$log"; then \
			echo "[PASS] $$log"; \
			pass=$$((pass + 1)); \
		else \
			fail=$$((fail + 1)); \
			cmd_file="$${log%_sim.log}_command.txt"; \
			echo ""; \
			echo "=FAILED RUN="; \
			echo "LOG: $$log"; \
			echo "RUN COMMAND:"; \
			if [ -f "$$cmd_file" ]; then \
				cat "$$cmd_file"; \
			else \
				echo "Command file not found"; \
			fi; \
			echo "FIRST 5 ERROR MESSAGES:"; \
			grep -E "UVM_ERROR|UVM_FATAL" "$$log" | head -n 5 || true; \
			{ \
				echo "FAILED RUN: $$log"; \
				echo "RUN COMMAND:"; \
				if [ -f "$$cmd_file" ]; then cat "$$cmd_file"; \
				else echo "Command file not found"; fi; \
				echo "FIRST 5 ERROR MESSAGES:"; \
				grep -E "UVM_ERROR|UVM_FATAL" "$$log" | head -n 5 || true; \
				echo ""; \
			} >> failed_analysis/failed_err_sig.txt; \
		fi; \
	done; \
	echo ""; \
	echo "TOTAL: $$total | PASSED: $$pass | FAILED: $$fail"; \

ACDB_FILES := $(wildcard ./cover_files/*cov_files/*.acdb)
ACDB_ARGS  := $(foreach f,$(ACDB_FILES),-i $(f))

FILENAME := $(shell date "+%Y%m%d_%H_%M")_merged_regression


REG_MERGES      := $(wildcard ./cover_database/*merged_regression.acdb)
REG_MERGE_ARGS  := $(foreach f,$(REG_MERGES),-i $(f))

check_dbs:
	@for f in $(REG_MERGES); do \
		echo "=== Checking $$f ==="; \
		vsim -c -do "onerror {quit -code 1}; acdb report -txt -i $$f -o /tmp/test_cov.txt; quit -code 0" || { echo "CORRUPT OR FAILING FILE: $$f"; exit 1; }; \
	done
	@echo "All individual regression merges passed!"

merge:
	vsim -c -do "acdb merge -o $(FILENAME).acdb $(ACDB_ARGS); acdb report -html -i $(FILENAME).acdb -o $(FILENAME).html; quit"
	mv $(FILENAME).acdb $(FILENAME).html cover_database/

merge_all:
	vsim -c -do "acdb merge -cov bfectapm -o final_master.acdb $(REG_MERGE_ARGS); acdb report -html -i final_master.acdb -o final_master_report.html; quit"

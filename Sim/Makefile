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
VERBOSITY ?= 200
TRANS ?= 0
DISABLE_ASSERTIONS ?= 0
RESET ?= 0

ARGS = $(OVERRIDE) \
       +NO_OF_TRANS=$(NO_OF_TRANS) \
       $(PLUSARG) \
       +WRITE=$(WRITE) \
       +BURST_OPERATION=$(BURST_OP) \
       +TRANSFER_SIZE=$(SIZE) \
       +UVM_VERBOSITY=$(VERBOSITY) \
	   +TRANSFER=$(TRANS) \
	   $(ASSERTION) \
	   +RESET_INSERT=$(RESET)

ifeq ($(PRELOAD_MEM),1)
   	PLUSARG = +MEM_INIT_FILE=$(MEM_FILE)
endif

ifneq ($(SEQ),$(BASE_SEQ))
    OVERRIDE += +uvm_set_type_override=$(BASE_SEQ),$(SEQ)
endif

ifeq ($(DISABLE_ASSERTIONS),1)
	ASSERTION += +DISABLE_ASSERTIONS=1
endif

ACTUAL_SEED := $(SEED)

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
T_name= ahb_test

database:
	@mkdir -p regression_database

comp:
	@mkdir -p log
	@mkdir -p regression_log
	@mkdir -p cover_files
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
		vsim -sv_seed $(ACTUAL_SEED) +access+r $(ARGS) work.$(TB_TOP);\
		if {$(WAVE)==1} {vcd add wave -r sim:/$(TB_TOP)/*};\
		run -all;\
		quit;\
	" 
	@echo "//===Simulation Ended===//"
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_sim.log log

run:
	@echo "//===Simulation Starts===//"
	vsimsa -l $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_sim.log -do "\
		vsim -sv_seed $(ACTUAL_SEED) +access+r $(ARGS) +traceassert -advdataflow -acdb -acdb_cov sbecfatm work.$(TB_TOP);\
		view assert;\
		if {$(WAVE)==1} {vcd add wave -r sim:/$(TB_TOP)/*};\
		run -all;\
		acdb save -o $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME).acdb;\
		acdb report -html -db $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME).acdb -o $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov.html;\
		quit;\
	" 
	@echo "//===Simulation Ended===//"
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_sim.log regression_log
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME).acdb $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov_files
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov.html $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov_files
	@mv $(SEQ)_$(ACTUAL_SEED)_$(CURRENT_TIME)_cov_files cover_files

clean:
	@rm -rf *.log log work wave cover_files regression_log

print:
	@echo "//===UVM Simulation Config===//"
	@echo "Seq Name: $(SEQ)"
	@echo "Command: vsim -sv_seed $(ACTUAL_SEED) +access+r $(ARGS) work.$(TB_TOP)"

full_simulation:sim print

regression:comp
	rm -rf cover_files/*cov_files;
	@echo "//===Regression Started===//"
	$(file < $(REG_CMD))
	make report
	mkdir -p regression_database/regression_log_$(CURRENT_TIME)
	mv regression_log regression_database/regression_log_$(CURRENT_TIME)
	@echo "//===Regression Ended===//"

report:
	@echo "//===Regression Report===//"
	@pass=0; fail=0; total=0; \
	for log in regression_log/*.log; do \
		[ -f "$$log" ] || continue; \
		total=$$((total + 1)); \
		if grep -q "UVM_ERROR :    0" "$$log" && grep -q "UVM_FATAL :    0" "$$log"; then \
			echo "[PASS] $$log"; \
			pass=$$((pass + 1)); \
		else \
			echo "[FAIL] $$log"; \
			fail=$$((fail + 1)); \
		fi; \
	done; \
	echo "TOTAL: $$total | PASSED: $$pass | FAILED: $$fail"; \

ACDB_FILES := $(wildcard ./cover_files/*cov_files/*.acdb)
ACDB_ARGS  := $(foreach f,$(ACDB_FILES),-i $(f))

FILENAME := $(shell date "+%Y%m%d_%H_%M")_merged_regression


REG_MERGES      := $(wildcard ./*merged_regression.acdb)
REG_MERGE_ARGS  := $(foreach f,$(REG_MERGES),-i $(f))

merge:
	vsim -c -do "acdb merge -o $(FILENAME).acdb $(ACDB_ARGS); acdb report -html -i $(FILENAME).acdb -o $(FILENAME).html; quit"

merge_all:
	vsim -c -do "acdb merge -o final_master.acdb $(REG_MERGE_ARGS); acdb report -html -i final_master.acdb -o final_master_report.html; quit"

# Vivado Makefile for direct Verilog testbench simulation
SHELL := /bin/bash
export PATH := /usr/bin:$(PATH)
export LIBRARY_PATH := /usr/lib/x86_64-linux-gnu:/lib/x86_64-linux-gnu

VIVADO_BIN = 
TOP = testbench
BUILD_ROOT := $(abspath .)
FILE_LIST = files_to_compile.txt
UVM_TESTNAME ?= base_test
SV_SEED ?= random
COV_ENABLE ?= 0
COV_TYPES ?= sbct
COV_DB_DIR ?= $(BUILD_ROOT)/coverage
COV_DB_NAME ?= $(UVM_TESTNAME)
COV_REPORT_DIR ?= $(COV_DB_DIR)/reports/$(COV_DB_NAME)
COV_EXCLUSION_FILE ?=
MERGE_COV_DB_DIR ?= $(COV_DB_DIR)
MERGE_COV_NAME ?= regression_merged
MERGE_COV_DIR ?= $(MERGE_COV_DB_DIR)/merged
MERGE_COV_REPORT_DIR ?= $(MERGE_COV_DB_DIR)/reports/$(MERGE_COV_NAME)
MERGE_COV_NAMES ?=
RESULTS_DIR ?= $(BUILD_ROOT)/test_results
RESULTS_COVERAGE_DIR ?= $(RESULTS_DIR)/coverage
REGRESSION_TESTS ?= \
	test_10_transaction_tx \
	test_10_transaction_rx \
	test_10_combi_tx_rx \
	test_basic_baud_test \
	test_100_mixed_tx_rx_same_t \
	test_100_mixed_tx_rx \
	test_baud_change \
	test_buffer_full \
	test_rst_on_the_fly \
	test_mixed_rst_f \
	test_buffer_full_rst_f \
	test_baud_change_rst_f \
	test_max_baud_b2b \
	test_multiple_baud_change \
	test_baud_data_remaining

COV_ON_VALUES := 1 true TRUE yes YES
ifeq ($(filter $(COV_ENABLE),$(COV_ON_VALUES)),)
	COV_XELAB_OPTS :=
	COV_XSIM_OPTS :=
	COV_XCRG_OPTS :=
else
	COV_XELAB_OPTS := --cov_db_dir $(COV_DB_DIR) --cov_db_name $(COV_DB_NAME) --cc_type $(COV_TYPES)
	COV_XSIM_OPTS := --cov_db_dir $(COV_DB_DIR) --cov_db_name $(COV_DB_NAME)
	COV_XCRG_OPTS := -cov_db_dir $(COV_DB_DIR) -cov_db_name $(COV_DB_NAME) -report_dir $(COV_REPORT_DIR) -report_format html
ifneq ($(strip $(COV_EXCLUSION_FILE)),)
	COV_XELAB_OPTS += --ccExclusionFile $(COV_EXCLUSION_FILE)
	COV_XCRG_OPTS += -ccExclusionFile $(COV_EXCLUSION_FILE)
endif
endif

.PHONY: all clean full_clean compile run run_headless run_gui coverage_report merge_cov_rep regression_headless

all: clean compile run

compile:
	mkdir -p $(COV_DB_DIR)
	$(VIVADO_BIN)/xvlog -work work --sv \
  		-L uvm \
  		-f $(BUILD_ROOT)/$(FILE_LIST)
	$(VIVADO_BIN)/xelab work.$(TOP) -L uvm --dpi_absolute --sv -d VIVADO -debug typical $(COV_XELAB_OPTS)

run:
	@seed="$(SV_SEED)"; \
	if [ "$$seed" = "random" ]; then \
		seed="$$(printf '%d%05d' "$$$$" "$$RANDOM")"; \
	fi; \
	echo "Using SV seed: $$seed"; \
	$(VIVADO_BIN)/xsim work.$(TOP) --R --sv_seed "$$seed" --testplusarg UVM_TESTNAME=$(UVM_TESTNAME) $(COV_XSIM_OPTS)
	@if grep -Eq "^ERROR:|^UVM_(ERROR|FATAL) /|^UVM_(ERROR|FATAL) : *[1-9]" xsim.log; then \
		echo "Simulation failed. See xsim.log"; \
		exit 1; \
	fi

run_headless:
	@seed="$(SV_SEED)"; \
	if [ "$$seed" = "random" ]; then \
		seed="$$(printf '%d%05d' "$$$$" "$$RANDOM")"; \
	fi; \
	echo "Using SV seed: $$seed"; \
	echo "Coverage mode: $(COV_ENABLE)"; \
	xvfb-run -a -s "-screen 0 1024x768x24 -ac" $(VIVADO_BIN)/xsim work.$(TOP) --g --sv_seed "$$seed" --testplusarg UVM_TESTNAME=$(UVM_TESTNAME) -gui -tclbatch $(BUILD_ROOT)/run_headless.tcl $(COV_XSIM_OPTS)
	@if grep -Eq "^Error:|^ERROR:|^UVM_(ERROR|FATAL) /|^UVM_(ERROR|FATAL) : *[1-9]" xsim.log; then \
		echo "Simulation failed. See xsim.log"; \
		exit 1; \
	fi
run_gui:
	@seed="$(SV_SEED)"; \
	if [ "$$seed" = "random" ]; then \
		seed="$$(printf '%d%05d' "$$$$" "$$RANDOM")"; \
	fi; \
	echo "Using SV seed: $$seed"; \
	$(VIVADO_BIN)/xsim work.$(TOP) --g --sv_seed "$$seed" --testplusarg UVM_TESTNAME=$(UVM_TESTNAME) -gui -tclbatch $(BUILD_ROOT)/run_gui.tcl $(COV_XSIM_OPTS)

coverage_report:
	@if [ -z "$(COV_XCRG_OPTS)" ]; then \
		echo "Coverage is disabled. Re-run with COV_ENABLE=1."; \
		exit 1; \
	fi
	mkdir -p $(COV_REPORT_DIR)
	$(VIVADO_BIN)/xcrg $(COV_XCRG_OPTS)

merge_cov_rep:
	@set -euo pipefail; \
	if [ "$(COV_ENABLE)" = "0" ]; then \
		echo "Coverage is disabled. Re-run with COV_ENABLE=1."; \
		exit 1; \
	fi; \
	db_names="$(MERGE_COV_NAMES)"; \
	if [ -z "$$db_names" ]; then \
		if [ ! -d "$(MERGE_COV_DB_DIR)/xsim.covdb" ]; then \
			echo "No functional coverage database directory found at $(MERGE_COV_DB_DIR)/xsim.covdb"; \
			exit 1; \
		fi; \
		db_names="$$(find "$(MERGE_COV_DB_DIR)/xsim.covdb" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)"; \
	fi; \
	if [ -z "$$db_names" ]; then \
		echo "No coverage databases found to merge."; \
		exit 1; \
	fi; \
	merge_args=""; \
	while IFS= read -r db_name; do \
		[ -n "$$db_name" ] || continue; \
		merge_args="$$merge_args -cov_db_name $$db_name"; \
	done <<< "$$db_names"; \
	mkdir -p "$(MERGE_COV_DIR)" "$(MERGE_COV_REPORT_DIR)"; \
	$(VIVADO_BIN)/xcrg -cov_db_dir "$(MERGE_COV_DB_DIR)" $$merge_args -merge_dir "$(MERGE_COV_DIR)" -merge_db_name "$(MERGE_COV_NAME)" -report_dir "$(MERGE_COV_REPORT_DIR)" -report_format html

regression_headless:
	@set -euo pipefail; \
	echo "[regression] results dir: $(RESULTS_DIR)"; \
	echo "[regression] coverage dir: $(COV_DB_DIR)"; \
	mkdir -p "$(RESULTS_DIR)" "$(RESULTS_COVERAGE_DIR)"; \
	rm -f "$(RESULTS_DIR)"/*.log "$(RESULTS_DIR)"/*.console "$(RESULTS_DIR)"/summary.tsv; \
	rm -rf "$(RESULTS_COVERAGE_DIR)"/*; \
	rm -rf "$(COV_DB_DIR)"; \
	compile_log="$(RESULTS_DIR)/compile.console"; \
	echo "[regression] compiling testbench"; \
	echo "[regression] Coverage mode: $(COV_ENABLE)"; \
	$(MAKE) clean compile COV_ENABLE="$(COV_ENABLE)" COV_TYPES="$(COV_TYPES)" COV_DB_DIR="$(COV_DB_DIR)" >"$$compile_log" 2>&1 || { \
		echo "Compile failed. See $$compile_log"; \
		exit 1; \
	}; \
	echo "[regression] compile done"; \
	printf "test\tstatus\tseed\tuvm_errors\tuvm_fatals\tsim_errors\tmonitor_cov\tscoreboard_summary\tcoverage_report\n" > "$(RESULTS_DIR)/summary.tsv"; \
	for test_name in $(REGRESSION_TESTS); do \
		console_log="$(RESULTS_DIR)/$${test_name}.console"; \
		xsim_copy="$(RESULTS_DIR)/$${test_name}.log"; \
		coverage_report_dir="$(RESULTS_COVERAGE_DIR)/$${test_name}"; \
		if [ "$(SV_SEED)" = "random" ]; then \
			test_seed="$$(printf '%d%05d' "$$$$" "$$RANDOM")"; \
		else \
			test_seed="$(SV_SEED)"; \
		fi; \
		echo "[regression] running $$test_name with seed $$test_seed"; \
		$(MAKE) run_headless UVM_TESTNAME="$$test_name" SV_SEED="$$test_seed" COV_ENABLE="$(COV_ENABLE)" COV_TYPES="$(COV_TYPES)" COV_DB_DIR="$(COV_DB_DIR)" COV_DB_NAME="$$test_name" >"$$console_log" 2>&1; \
		run_status=$$?; \
		if [ -f "$(BUILD_ROOT)/xsim.log" ]; then \
			cp "$(BUILD_ROOT)/xsim.log" "$$xsim_copy"; \
		else \
			: > "$$xsim_copy"; \
		fi; \
		uvm_errors="$$(grep -Eo "UVM_ERROR : *[0-9]+" "$$xsim_copy" | tail -n 1 | awk '{print $$3}')"; \
		uvm_fatals="$$(grep -Eo "UVM_FATAL : *[0-9]+" "$$xsim_copy" | tail -n 1 | awk '{print $$3}')"; \
		sim_errors="$$(grep -Ec "^Error:|^ERROR:" "$$xsim_copy" || true)"; \
		monitor_cov="$$(grep "Basic functional coverage =" "$$xsim_copy" | awk -F'= ' '{print $$2}' | paste -sd ',' -)"; \
		scoreboard_summary="$$(grep "Scoreboard summary:" "$$xsim_copy" | tail -n 1 | sed 's/.*Scoreboard summary: //')"; \
		coverage_report=none; \
		if [ "$(COV_ENABLE)" != "0" ]; then \
			echo "[regression] generating coverage report for $$test_name"; \
			$(MAKE) coverage_report COV_ENABLE="$(COV_ENABLE)" COV_TYPES="$(COV_TYPES)" COV_DB_DIR="$(COV_DB_DIR)" COV_DB_NAME="$$test_name" COV_REPORT_DIR="$$coverage_report_dir" >>"$$console_log" 2>&1 || true; \
			if [ -f "$$coverage_report_dir/dashboard.html" ]; then \
				coverage_report="$$coverage_report_dir/dashboard.html"; \
			elif [ -f "$$coverage_report_dir/index.html" ]; then \
				coverage_report="$$coverage_report_dir/index.html"; \
			elif [ -d "$$coverage_report_dir" ]; then \
				coverage_report="$$coverage_report_dir"; \
			fi; \
		fi; \
		[ -n "$$uvm_errors" ] || uvm_errors=0; \
		[ -n "$$uvm_fatals" ] || uvm_fatals=0; \
		[ -n "$$sim_errors" ] || sim_errors=0; \
		[ -n "$$scoreboard_summary" ] || scoreboard_summary=none; \
		[ -n "$$monitor_cov" ] || monitor_cov=none; \
		if [ "$$run_status" -eq 0 ]; then \
			status=PASS; \
		else \
			status=FAIL; \
		fi; \
		echo "[regression] $$test_name -> $$status"; \
		printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$$test_name" "$$status" "$$test_seed" "$$uvm_errors" "$$uvm_fatals" "$$sim_errors" "$$monitor_cov" "$$scoreboard_summary" "$$coverage_report" >> "$(RESULTS_DIR)/summary.tsv"; \
	done; \
	echo "[regression] summary: $(RESULTS_DIR)/summary.tsv"
clean:
	rm -rf xsim.dir
	rm -rf .Xil
	rm -rf xelab* xsim* xvlog* *.wdb *.log

full_clean: clean
	rm -rf $(COV_DB_DIR)
	rm -rf $(RESULTS_DIR)

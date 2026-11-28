# ============================================================================
# Markhor scalar core - ModelSim / Questa flow
#
#   make            compile + run the testbench in batch mode (no GUI)
#   make compile    compile only
#   make sim        batch simulation (needs a prior compile)
#   make gui        open the GUI with waves loaded
#   make lint       compile with extra lint checks
#   make clean
#
# Override on the command line, e.g.:
#   make IMEM=sw/programs/other/imem.hex
#   make TOP=tb_mkr_core DMEM_DUMP=build/dmem_out.hex
# ============================================================================

# ---- project settings -------------------------------------------------------
CORE      := mkr
TOP       := tb_$(CORE)_core
FILELIST  := filelists/$(CORE)_core.f
TB_SV     := dv/tb/$(TOP).sv

# program images loaded through +MKR_IMEM_INIT / +MKR_DMEM_INIT
IMEM      := sw/programs/uart_demo/imem.hex
DMEM      := sw/programs/uart_demo/dmem.hex
# optional: set to a file name to dump data memory on every store
DMEM_DUMP :=

WORK      := work
BUILD     := build
TIME_RES  := ps

# ---- tools ------------------------------------------------------------------
VLIB      := vlib
VLOG      := vlog
VSIM      := vsim

# RTL files = filelist minus comments/blank lines (packages are listed first)
RTL_SRCS  := $(shell grep -v -E '^[[:space:]]*(\#|//|$$)' $(FILELIST))

VLOG_OPTS := -work $(WORK) -sv
VSIM_OPTS := -t $(TIME_RES) -voptargs=+acc

PLUSARGS  := +MKR_IMEM_INIT=$(IMEM) +MKR_DMEM_INIT=$(DMEM)
ifneq ($(strip $(DMEM_DUMP)),)
PLUSARGS  += +MKR_DMEM_DUMP=$(DMEM_DUMP)
endif

WAVE_DO   := dv/wave.do

.PHONY: all compile sim gui lint clean help
.DEFAULT_GOAL := all

all: compile sim

help:
	@sed -n '2,14p' Makefile

# ---- compile ----------------------------------------------------------------
# One vlog call keeps the filelist order, so packages compile before modules.
compile: $(BUILD)/.compiled

$(BUILD)/.compiled: $(RTL_SRCS) $(TB_SV) $(FILELIST) | $(WORK)
	@echo "### COMPILING (ModelSim) ###"
	$(VLOG) $(VLOG_OPTS) $(RTL_SRCS) $(TB_SV)
	@mkdir -p $(BUILD)
	@touch $@

$(WORK):
	$(VLIB) $(WORK)

lint: | $(WORK)
	@echo "### LINT ###"
	$(VLOG) $(VLOG_OPTS) -lint -pedanticerrors $(RTL_SRCS) $(TB_SV)

# ---- simulate ---------------------------------------------------------------
# $stop in the testbench halts the run; 'quit -f' then leaves vsim cleanly.
sim: compile
	@echo "### RUNNING SIMULATION (batch) ###"
	$(VSIM) -c $(VSIM_OPTS) -L $(WORK) $(WORK).$(TOP) $(PLUSARGS) \
		-do "log -r /*; run -all; quit -f"

gui: compile
	@echo "### OPENING MODELSIM GUI ###"
	$(VSIM) $(VSIM_OPTS) -L $(WORK) $(WORK).$(TOP) $(PLUSARGS) \
		-do "if {[file exists $(WAVE_DO)]} {do $(WAVE_DO)} else {add wave -r /$(TOP)/*}; run -all"

# ---- cleanup ----------------------------------------------------------------
clean:
	@echo "Cleaning..."
	rm -rf $(WORK) $(BUILD) transcript vsim.wlf wlft* *.vcd *.wlf modelsim.ini
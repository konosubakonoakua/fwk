# -------------------------------------------------------------------------------
# --          ____  _____________  __                                          --
# --         / __ \/ ____/ ___/\ \/ /                 _   _   _                --
# --        / / / / __/  \__ \  \  /                 / \ / \ / \               --
# --       / /_/ / /___ ___/ /  / /               = ( M | S | K )=             --
# --      /_____/_____//____/  /_/                   \_/ \_/ \_/               --
# --                                                                           --
# -------------------------------------------------------------------------------
# main MSK FPGA Firmware Framework Make-file



# ----------------------------------------------------------------------------
# check if there is xtclsh in path
define NOXTCLSH_MSG
No 'xtclsh' in PATH
Consider running Xilinx settings script: source $${XILINX_PATH}/settings64.sh

endef

define WRONGPATH_MSG
Rynning Makefile from framwork location, run it from 1 level up project

endef

ifeq (, $(shell which xtclsh))
$(error $(NOXTCLSH_MSG))
else
$(info xtclsh: $(shell which xtclsh)					)
endif

ifneq (,$(wildcard ./src/main.tcl))
$(error $(WRONGPATH_MSG))
endif

# ----------------------------------------------------------------------------
# default message
default:
	@echo "Make for Firmware Framework projects."
	@echo "Option :"
	@echo "  make project                  - generate project based on the configuration"
	@echo "  make gui                      - open generated project based on the configuration"
	@echo "  make build                    - build generated project based on the configuration"
	@echo "  make xise                     - Xilinx generate xise project"
	@echo "  make xise_gui                 - Xilinx open generated project with ISE"
	@echo "  make xise_build               - Xilinx build xise project (implementation + bit + map file generation)"


# ----------------------------------------------------------------------------
# default variables
cfg=default

ifeq (,$(wildcard cfg/$(cfg).cfg))
$(error Configuration file: cfg/$(cfg).cfg :do not exist)
else
cfgFile=cfg/$(cfg).cfg
endif

# ----------------------------------------------------------------------------
# load configuration from file
cfg:
  $(info Including config file: $(cfgFile) )
	include $(cfgFile)

# ----------------------------------------------------------------------------
# Tool independent generic commands
# generate project with the tool based on configuration
project: cfg $(ToolType)

# open project GUI with the tool based on configuration
gui: cfg $(ToolType)_gui

build: cfg $(ToolType)_build

clean: cfg $(ToolType)_clean

info:
	@cd fwk/src/; xtclsh main.tcl info -c ${cfg}.cfg


# ----------------------------------------------------------------------------
# Xilinx ISE
xise: cfg
	@cd fwk/src/; xtclsh main.tcl info create -c ${cfg}.cfg -t xise

xise_build: cfg
	@cd fwk/src/; xtclsh main.tcl info build -c ${cfg}.cfg -t xise

xise_clean:
	@cd fwk/src/; xtclsh main.tcl clean -c ${cfg}.cfg -t xise

xise_gui:
	@cd prj/${ProjectName}_${ProjectConf} ; ise ${ProjectName}_${ProjectConf}.xise

# ----------------------------------------------------------------------------
# Xilinx planahead
planahead: cfg
	@cd fwk/src/; \
	planAhead -mode tcl -source ./main.tcl \
	-notrace -journal ../../prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log ../../prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs "info create -c ${cfg}.cfg -t planahead"

planahead_build: cfg
	@cd fwk/src/; \
	planAhead -mode tcl -source ./main.tcl \
	-notrace -journal ../../prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log ../../prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs "info build -c ${cfg}.cfg -t planahead"

planahead_gui:
	@cd prj/${ProjectName}_${ProjectConf} ; \
	planAhead ${ProjectName}_${ProjectConf}.ppr \
	-notrace -journal ${ProjectName}_${ProjectConf}.jou \
	-log ${ProjectName}_${ProjectConf}.log

planahead_clean:
	@cd fwk/src/; xtclsh main.tcl clean -c ${cfg}.cfg -t planahead

# ----------------------------------------------------------------------------
# Xilinx Vivado
vivado: cfg
	@cd fwk/src/; \
	vivado -mode tcl -source ./main.tcl \
	-notrace -journal ../../prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log ../../prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs info create -c ${cfg}.cfg -t vivado

vivado_build: cfg
	@cd fwk/src/; \
	vivado -mode tcl -source ./main.tcl \
	-notrace -journal ../../prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log ../../prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs info build -c ${cfg}.cfg -t vivado

vivado_gui:
	@cd prj/${ProjectName}_${ProjectConf} ; \
	vivado ${ProjectName}_${ProjectConf}.xpr \
	-notrace -journal ${ProjectName}_${ProjectConf}.jou \
	-log ${ProjectName}_${ProjectConf}.log

vivado_clean:
	@cd fwk/src/; xtclsh main.tcl clean -c ${cfg}.cfg -t vivado


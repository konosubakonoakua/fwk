# -------------------------------------------------------------------------------
# --          ____  _____________  __                                          --
# --         / __ \/ ____/ ___/\ \/ /                 _   _   _                --
# --        / / / / __/  \__ \  \  /                 / \ / \ / \               --
# --       / /_/ / /___ ___/ /  / /               = ( M | S | K )=             --
# --      /_____/_____//____/  /_/                   \_/ \_/ \_/               --
# --                                                                           --
# -------------------------------------------------------------------------------
# main MSK FPGA Firmware Framework Make-file


SHELL = /bin/bash -c
COLORTERM = 1

ifeq (${COLORTERM},1)
	# Text Colors
	COLOR_BLACK = "\033[0;30m"
	COLOR_RED = "\033[0;31m"
	COLOR_GREEN = "\033[0;32m"
	COLOR_YELLOW = "\033[0;33m"
	COLOR_BLUE = "\033[0;34m"
	COLOR_MAGENTA = "\033[0;35m"
	COLOR_CYAN = "\033[0;36m"
	COLOR_WHITE = "\033[0;37m"
	COLOR_RESET = "\033[0m"
else
	# Text Colors
	COLOR_BLACK = ""
	COLOR_RED = ""
	COLOR_GREEN = ""
	COLOR_YELLOW = ""
	COLOR_BLUE = ""
	COLOR_MAGENTA = ""
	COLOR_CYAN = ""
	COLOR_WHITE = ""
	COLOR_RESET = ""
endif

# FWK_TOPDIR := $(dir $(realpath $(firstword $(MAKEFILE_LIST))))
FWK_TOPDIR := $(shell dirname $(realpath $(firstword $(MAKEFILE_LIST))))

# python packages installed with "make env" and "make env_dev"
FWK_PIP_VERSION ?= ">=25.0,<25.1"
FWK_JINJA2_CLI_VERSION ?= "==0.8.*"
FWK_CMAKE_VERSION ?= "==3.31.*"
FWK_COCOTB_VERSION ?= "==1.9.*"
FWK_COCOTBEXT_AXI_VERSION ?= "==0.1.*"
FWK_COCOTBEXT_SPI_VERSION ?= "==0.5.*"
FWK_COCOTB_COVERAGE_VERSION ?= "==1.2.*"
FWK_VUNIT_VERSION ?= "==4.7.*"
FWK_DEBUGPY_VERSION ?= "==1.8.*"
FWK_PYUVM_VERSION ?= "==3.0.*"
FWK_PYTEST_VERSION ?= "==8.3.*"
FWK_NUMPY_VERSION ?= "==2.0.*"
FWK_SCIPY_VERSION ?= "==1.13.*"
FWK_MATPLOTLIB_VERSION ?= "==3.9.*"

.PHONY: config install install_dev env env_dev version

export FWK_TOPDIR

# include local environment variables if exists
-include .local.env
# ----------------------------------------------------------------------------
# check if there is xtclsh in path
define NOXTCLSH_MSG
No 'xtclsh' in PATH
Consider running Xilinx settings script: source $${XILINX_PATH}/settings64.sh

endef

define WRONGPATH_MSG
Running Makefile from framwork location, run it from 1 level up project

endef


# use xtclsh if available, else tclsh
ifneq (, $(shell which xtclsh))
TCLSH := $(shell which xtclsh)
else
TCLSH := $(shell which tclsh)
endif
$(info TCL shell: $(TCLSH))

ifneq (,$(wildcard ./src/fwk.tcl))
$(error $(WRONGPATH_MSG))
endif

# ------------------------------------------------------------------------------
# check and set VENV
VENV_NAME?=.venv
VIRTUAL_ENV=$(PWD)/${VENV_NAME}
PYTHON=${VENV_NAME}/bin/python

define NOVIRT_ENV
WARNING
No virtual enviroment '$(VIRTUAL_ENV)' found.
Trying to use globally installed tools.
Please run 'make env' first to have all needed tools intalled locally in virtual env.

endef
# ------------------------------------------------------------------------------
# HELP
define HELPMSG0
#tag::adocHelp[]
Makefile for Firmware Framework projects.
  make <target>
  make <target> cfg=config
  make <target> cfgFile=cfg/config.cfg

  Target :
    -- generic
    make project            - generate project based on the configuration
    make gui                - open generated project based on the configuration
    make sdk                - open SDK based on the configuration
    make synthHdl           - build generated project based on the configuration
    make build              - build generated project based on the configuration
    make sim                - run simlation of generated project based on the configuration
    make csim               - run C simlation of generated project based on the configuration
    make clean              - clean project build folder
    make info               - print configuration
    make version            - generate the .version file containing project information
    -- Tool Depended
    make <ToolType>         - generate Tool project
    make <ToolType>_gui     - open generated project with Tool GUI
    make <ToolType>_sdk     - open SDK with Tool GUI
    make <ToolType>_build   - build tool project (implementation + bit)
#end::adocHelp[]
endef

# filter out adoc tags
HELPMSG1=$(subst \#tag::adocHelp[],,$(HELPMSG0))
HELPMSG=$(subst \#end::adocHelp[],,$(HELPMSG1))

# ----------------------------------------------------------------------------
# default message
default:
	$(info $(HELPMSG))


set_venv:
  ifeq (,$(wildcard $(VIRTUAL_ENV)/bin/activate))
  $(warning ${NOVIRT_ENV})
  else
  $(info VIRTUAL ENVIRONMENT: $(VIRTUAL_ENV))
  export BASH_ENV=$(VIRTUAL_ENV)/bin/activate
  endif


# ----------------------------------------------------------------------------
# default variables
cfg?=default

ifeq (,$(wildcard cfg/$(cfg).cfg))
$(error Configuration file: cfg/$(cfg).cfg :do not exist)
else
cfgFile=cfg/$(cfg).cfg
endif

# ----------------------------------------------------------------------------
# load configuration from files
include cfg/default.cfg
$(info Including config file: $(cfgFile) )
include $(cfgFile)
ProjectFolder=prj/${ProjectName}_${ProjectConf}

# Detect MS Windows (only Windows should have $OS set)
# https://stackoverflow.com/a/4511164
ifdef OS
	MKDIR_P=mkdir
	FixPath=$(subst /,\,$1)
else
	MKDIR_P=mkdir -p
	FixPath=$1
endif

# ----------------------------------------------------------------------------
# YOCTO - include always to have auto completion in bash
#ifeq ($(ToolType),yocto)
include fwk/yocto.mk
#endif

ifeq ($(ToolType),vitis_hls)
hls_target=none
# Check if Vitis_HLS root directory set
ifdef XILINX_HLS
$(info XILINX_HLS is defined as $(XILINX_HLS))
else
$(error XILINX_HLS is not defined! Please consider adding the path to "../Xilinx/Vitis_HLS/<version>/" to enviroment variables)
endif
endif

# ----------------------------------------------------------------------------
# test cases
ifdef FWK_TEST
GHDL_TESTS=-R ${FWK_TEST}
endif

# ----------------------------------------------------------------------------
# export all makefile variables to child processes
export

# ----------------------------------------------------------------------------
# TARGETS
# ----------------------------------------------------------------------------
# load config files
config: $(ProjectFolder) set_venv

${ProjectFolder}:
	$(MKDIR_P) $(call FixPath,${ProjectFolder})

# ----------------------------------------------------------------------------
# Install all dependencies in local environment
$(VIRTUAL_ENV):
	@echo -e ${COLOR_GREEN}\\n\# INFO: Creating python virtual environment in $(VENV_NAME)
	@echo -e ${COLOR_RESET}
	python3 -m venv $(VIRTUAL_ENV)
  export BASH_ENV=$(VIRTUAL_ENV)/bin/activate

install: env
install_dev: env_dev

# ----------------------------------------------------------------------------
# Install build tools. Required to generate firmware projects
env: $(VIRTUAL_ENV)
	@echo -e ${COLOR_GREEN}\\n\# INFO: Installing python packages:${COLOR_CYAN}
	@echo -e \\tpip${FWK_PIP_VERSION}
	@echo -e \\tjinja2-cli${FWK_JINJA2_CLI_VERSION}
	@echo -e ${COLOR_RESET}

	pip install pip${FWK_PIP_VERSION}
	pip install jinja2-cli${FWK_JINJA2_VERSION}
	pip install -e fwk/tls/desyrdl


# ----------------------------------------------------------------------------
# Install development tools. Not required to build firmware projects
env_dev: env
	@echo -e ${COLOR_GREEN}\\n\# INFO: Installing development python packages:${COLOR_CYAN}
	@echo -e \\tcmake${FWK_CMAKE_VERSION}
	@echo -e \\tcocotb${FWK_COCOTB_VERSION}
	@echo -e \\tcocotbext-axi${FWK_COCOTBEXT_AXI_VERSION}
	@echo -e \\tcocotbext-spi${FWK_COCOTBEXT_SPI_VERSION}
	@echo -e \\tvunit_hdl${FWK_VUNIT_VERSION}
	@echo -e \\tpyuvm${FWK_PYUVM_VERSION}
	@echo -e \\tpytest${FWK_PYTEST_VERSION}
	@echo -e \\tnumpy${FWK_NUMPY_VERSION}
	@echo -e \\tscipy${FWK_SCIPY_VERSION}
	@echo -e \\tmatplotlib${FWK_MATPLOTLIB_VERSION}
	@echo -e ${COLOR_RESET}

	pip install cmake${FWK_CMAKE_VERSION}
	pip install cocotb${FWK_COCOTB_VERSION}
	pip install cocotbext-axi${FWK_COCOTBEXT_AXI_VERSION}
	pip install cocotbext-spi${FWK_COCOTBEXT_SPI_VERSION}
	pip install cocotb-coverage${FWK_COCOTB_COVERAGE_VERSION}
	pip install vunit_hdl${FWK_VUNIT_VERSION}
	pip install debugpy${FWK_DEBUGPY_VERSION}
	pip install pyuvm${FWK_PYUVM_VERSION}
	pip install pytest${FWK_PYTEST_VERSION}
	pip install numpy${FWK_NUMPY_VERSION}
	pip install scipy${FWK_SCIPY_VERSION}
	pip install matplotlib${FWK_MATPLOTLIB_VERSION}

# ----------------------------------------------------------------------------
# Tool independent generic commands
# generate project with the tool based on configuration
project: config $(ToolType)

# open project GUI with the tool based on configuration
gui: config $(ToolType)_gui

# open SDK with the tool based on configuration
sdk: config $(ToolType)_sdk

synthHdl: config $(ToolType)_synthHdl

build: config $(ToolType)_build

postbuild: config $(ToolType)_postbuild

sim: config $(ToolType)_sim

test: config $(ToolType)_sim

tests_tool_info: config $(ToolType)_test_info

csim: config $(ToolType)_csim

clean: config $(ToolType)_clean

synth: config $(ToolType)_synth

info: config
	$(TCLSH) ./fwk/src/main.tcl info -c ${cfgFile} -t shell --colorterm ${COLORTERM} --exit

version: config
	$(TCLSH) ./fwk/src/main.tcl version -c ${cfgFile} -t shell --colorterm ${COLORTERM} --exit

init: config
	$(TCLSH) ./fwk/src/main.tcl init -c ${cfgFile} -t shell --colorterm ${COLORTERM} --exit

tests_info: config
	$(TCLSH) ./fwk/src/main.tcl init test_info -c ${cfgFile} -t shell --colorterm ${COLORTERM} --exit

map: config
	$(TCLSH) ./fwk/src/main.tcl init addr -c ${cfgFile} -a map -t shell --colorterm ${COLORTERM} --exit

rdl: config
	$(TCLSH) ./fwk/src/main.tcl init addr -c ${cfgFile} -a rdl -t shell --colorterm ${COLORTERM} --exit

dts: config $(ToolType)_dts

# ----------------------------------------------------------------------------
# Xilinx ISE
xise: config
	xtclsh ./fwk/src/main.tcl init create -c ${cfgFile} -t xise --exit --colorterm ${COLORTERM}

xise_build: config
	xtclsh ./fwk/src/main.tcl init build -c ${cfgFile} -t xise --exit --colorterm ${COLORTERM}

xise_postbuild: config
	xtclsh ./fwk/src/main.tcl init postbuild -c ${cfgFile} -t xise --exit --colorterm ${COLORTERM}

xise_clean:
	xtclsh ./fwk/src/main.tcl clean -c ${cfgFile} -t xise --exit --colorterm ${COLORTERM}

xise_gui:
	@cd prj/${ProjectName}_${ProjectConf} ; ise ${ProjectName}_${ProjectConf}.xise

# ----------------------------------------------------------------------------
# Xilinx planahead
planahead: config
	planAhead -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs "init create -c ${cfgFile} -t planahead --exit --colorterm ${COLORTERM}"

planahead_build: config
	planAhead -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs "init build -c ${cfgFile} -t planahead --exit --colorterm ${COLORTERM}"

planahead_postbuild: config
	planAhead -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs "init postbuild -c ${cfgFile} -t planahead --exit --colorterm ${COLORTERM}"

planahead_gui: config
	@cd prj/${ProjectName}_${ProjectConf} ; \
	planAhead ${ProjectName}_${ProjectConf}.ppr \
	-journal ${ProjectName}_${ProjectConf}.jou \
	-log ${ProjectName}_${ProjectConf}.log \
	-source ../../fwk/src/main.tcl -notrace  -tclargs "init gui -c ../../${cfgFile} -t planahead"

planahead_clean:
	$(TCLSH) ./fwk/src/main.tcl clean -c ${cfgFile} -t planahead  --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# Xilinx Vivado
vivado: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init create -c ${cfgFile} -t vivado --exit --colorterm ${COLORTERM}

vivado_synthHdl: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init synthHdl -c ${cfgFile} -t vivado --exit --colorterm ${COLORTERM}

vivado_build: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init build -c ${cfgFile} -t vivado --exit --colorterm ${COLORTERM}

vivado_postbuild: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init postbuild -c ${cfgFile} -t vivado --exit --colorterm ${COLORTERM}

vivado_sim: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init simulate -c ${cfgFile} -t vivado --exit --colorterm ${COLORTERM}

vivado_gui: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init gui -c ${cfgFile} -t vivado

vivado_shell: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init shell -c ${cfgFile} -t vivado --colorterm ${COLORTERM}

vivado_dts: vitis_dts

vivado_sdk: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init sdk -c ${cfgFile} -t vivado --exit  --colorterm ${COLORTERM}

vivado_map: config
	vivado -mode tcl -source ./fwk/src/main.tcl \
	-notrace -journal prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.jou \
	-log prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log \
	-tclargs init addr -c ${cfgFile} -t vivado -a $(AddrType) --exit --colorterm ${COLORTERM}

vivado_clean:
	$(TCLSH) ./fwk/src/main.tcl clean -c ${cfgFile} -t vivado --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# xsdk
xsdk: config
	xsct -eval source ./fwk/src/main.tcl init create -c ${cfgFile} -t xsdk --exit --colorterm ${COLORTERM}

xsdk_build:
	xsct -eval source ./fwk/src/main.tcl init build -c ${cfgFile} -t xsdk --exit --colorterm ${COLORTERM}

xsdk_postbuild:
	xsct -eval source ./fwk/src/main.tcl init postbuild -c ${cfgFile} -t xsdk --exit --colorterm ${COLORTERM}

xsdk_clean:
	xsct -eval source ./fwk/src/main.tcl init clean -c ${cfgFile} -t xsdk --exit

xsdk_gui:
	xsdk -workspace prj

# ----------------------------------------------------------------------------
# rust_hdl ( VHDL-LS )
vhdl_ls: rust_hdl
rust_hdl: config
	$(TCLSH) ./fwk/src/main.tcl init create -c ${cfgFile} -t rust_hdl --exit --colorterm ${COLORTERM}

vhdl_ls: rust_hdl_clean
rust_hdl_clean: config
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t rust_hdl --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# teros_hdl
teros_hdl: config
	$(TCLSH) ./fwk/src/main.tcl init create -c ${cfgFile} -t teros_hdl --exit --colorterm ${COLORTERM}

teros_hdl_clean: config
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t teros_hdl --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# vhd tool
vhdl_tool: config
	$(TCLSH) ./fwk/src/main.tcl init create -c ${cfgFile} -t vhdl_tool --exit --colorterm ${COLORTERM}

vhdl_tool_clean: config
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t vhdl_tool --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# ghdl
ghdl : config
	$(TCLSH) ./fwk/src/main.tcl init create -c ${cfgFile} -t ghdl --exit --colorterm ${COLORTERM}
	@echo -e "\033[1;36m== CMAKE ==\033[0m"
	@cmake -S  prj/${ProjectName}_${ProjectConf}/ -B  prj/${ProjectName}_${ProjectConf}/
# @cd prj/${ProjectName}_${ProjectConf}/ && cmake  ./

ghdl_test_info : config
	$(TCLSH) ./fwk/src/main.tcl init test_info -c ${cfgFile} -t ghdl --exit --colorterm ${COLORTERM}

ghdl_sim : config
	@echo -e "\n\033[1;36m== GHDL SIM ==\033[0m"
	@echo -e "Run simulation of project in: prj/${ProjectName}_${ProjectConf}"
	@echo -e "\n\033[1;36m== GHDL ELABORATE ==\033[0m"
	@$(MAKE) -C prj/${ProjectName}_${ProjectConf} -s ${ProjectName}_${ProjectConf}_elab
	@echo -e "\n\033[1;36m== GHDL RUN ==\033[0m"
  # @env CTEST_OUTPUT_ON_FAILURE=TRUE # not needed when --verbose flag is active, will duplicate log
	@$(MAKE) -C prj/${ProjectName}_${ProjectConf} -s test ARGS="--verbose ${GHDL_TESTS} --output-junit ghdl_test_results.xml"
	@cp prj/${ProjectName}_${ProjectConf}/ghdl_test_results.xml out/${ProjectName}_${ProjectConf}

# @cmake --build prj/${ProjectName}_${ProjectConf}/ -t ${ProjectName}_${ProjectConf}_elab
# @ctest --test-dir prj/${ProjectName}_${ProjectConf}/ --verbose

ghdl_build : config
	@echo -e "\n\033[1;36m== GHDL SYNTH ==\033[0m"
	@$(MAKE) -C prj/${ProjectName}_${ProjectConf} -s ${ProjectName}_${ProjectConf}_synth

ghdl_clean : config
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t ghdl --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# modelsim
modelsim : config
	vsim -c -logfile prj/${ProjectName}_${ProjectConf}/modelsim.log -do "do ./fwk/src/main.tcl init create -c ${cfgFile} -t modelsim --exit --colorterm ${COLORTERM}"

modelsim_gui : config
	vsim -appendlog -logfile prj/${ProjectName}_${ProjectConf}/modelsim.log -do "do ./fwk/src/main.tcl init simulate -c ${cfgFile} -t modelsim --colorterm ${COLORTERM}"

modelsim_sim : config
	@echo -e "\n\033[1;36m== MODELSIM SIM ==\033[0m"
	vsim -c -appendlog -logfile prj/${ProjectName}_${ProjectConf}/modelsim.log -do "do ./fwk/src/main.tcl init simulate -c ${cfgFile} -t modelsim --exit --colorterm ${COLORTERM}"

modelsim_test_info : config
	$(TCLSH) ./fwk/src/main.tcl init test_info -c ${cfgFile} -t modelsim --exit --colorterm ${COLORTERM}

modelsim_clean:
	$(TCLSH) ./fwk/src/main.tcl clean -c ${cfgFile} -t modelsim

# ----------------------------------------------------------------------------
# cocotb
cocotb : config
	$(TCLSH) ./fwk/src/main.tcl init create -c ${cfgFile} -t cocotb --exit --colorterm ${COLORTERM}

cocotb_test_info : config
	$(TCLSH) ./fwk/src/main.tcl init test_info -c ${cfgFile} -t cocotb --exit --colorterm ${COLORTERM}

cocotb_sim : config
	$(TCLSH) ./fwk/src/main.tcl init simulate -c ${cfgFile} -t cocotb --exit --colorterm ${COLORTERM}

cocotb_gui : config
	gtkwave prj/${ProjectName}_${ProjectConf}/dump.ghw

cocotb_clean : config
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t cocotb --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# vunit
vunit : config
	$(TCLSH) ./fwk/src/main.tcl init create -c ${cfgFile} -t vunit --exit --colorterm ${COLORTERM}

vunit_test_info : config
	$(TCLSH) ./fwk/src/main.tcl init test_info -c ${cfgFile} -t vunit --exit --colorterm ${COLORTERM}

vunit_sim : config
	$(TCLSH) ./fwk/src/main.tcl init simulate -c ${cfgFile} -t vunit --exit --colorterm ${COLORTERM}

vunit_gui: FWK_VUNIT_ARGS+="-g"
vunit_gui: config vunit_sim

vunit_clean:
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t vunit --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# vitis
vitis:
	xsct -eval source ./fwk/src/main.tcl init create -c ${cfgFile} -t vitis --exit  --colorterm ${COLORTERM}

vitis_build:
	xsct -eval source ./fwk/src/main.tcl init build -c ${cfgFile} -t vitis --exit  --colorterm ${COLORTERM}

vitis_postbuild:
	xsct -eval source ./fwk/src/main.tcl init postbuild -c ${cfgFile} -t vitis --exit  --colorterm ${COLORTERM}

vitis_dts:
	xsct -eval source ./fwk/src/main.tcl dts -c ${cfgFile} -t vitis --exit --colorterm ${COLORTERM}

vitis_gui:
	@echo -e ${COLOR_BLUE}"Starting Vitis GUI..."${COLOR_RESET}
	@cd prj/${ProjectName}_${ProjectConf} && \
	if vitis -help 2>&1 | grep -q -- "--classic"; then \
		echo -e ${COLOR_CYAN}"--classic flag detected. Launching Vitis with --classic option"${COLOR_RESET}; \
		vitis --classic --workspace .; \
	else \
		echo -e ${COLOR_CYAN}"--classic flag not detected. Launching Vitis without it"${COLOR_RESET}; \
		vitis --workspace .; \
	fi

vitis_clean:
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t vitis --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# vitis hls
vitis_hls:
	$(MKDIR_P) prj/${ProjectName}_${ProjectConf}/csim
	export hls_target=vitis_hls; \
	vitis_hls ./fwk/src/fwk_load_hls.tcl
	@echo -e "\n\033[1;36m== cmake (csim) project ==\033[0m"
	@cd prj/${ProjectName}_${ProjectConf}/csim && cmake -DCMAKE_EXPORT_COMPILE_COMMANDS=ON ../
	@ln -fs prj/${ProjectName}_${ProjectConf}/csim/compile_commands.json .

vitis_hls_sim:
	export hls_target=vitis_hls_sim; \
	$(TCLSH) ./fwk/src/fwk_load_hls.tcl

vitis_hls_csim:
	@echo -e "\n\033[1;36m== Compile ==\033[0m"
	$(MAKE) -C prj/${ProjectName}_${ProjectConf}/csim -s
	@echo -e "\n\033[1;36m== CTest ==\033[0m"
	$(MAKE) -C prj/${ProjectName}_${ProjectConf}/csim -s test ARGS="-V"

vitis_hls_synth:
	export hls_target=vitis_hls_synth; \
	vitis_hls ./fwk/src/fwk_load_hls.tcl

vitis_hls_build:
	export hls_target=vitis_hls_build; \
	vitis_hls ./fwk/src/fwk_load_hls.tcl

vitis_hls_gui:
	cd prj/${ProjectName}_${ProjectConf}; \
	vitis_hls -p $(hls_project);

vitis_hls_clean:
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t vitis_hls --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# appguru
appguru: config
	$(TCLSH) ./fwk/src/main.tcl init create -c ${cfgFile} -t appguru --exit --colorterm ${COLORTERM}

appguru_build: config
	$(TCLSH) ./fwk/src/main.tcl init build -c ${cfgFile} -t appguru --exit --colorterm ${COLORTERM}

appguru_postbuild: config
	$(TCLSH) ./fwk/src/main.tcl init postbuild -c ${cfgFile} -t appguru --exit --colorterm ${COLORTERM}

appguru_clean:
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t appguru --exit --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# Libero by Microchip (fka Microsemi)
libero: config
	libero SCRIPT:./fwk/src/main.tcl \
	"SCRIPT_ARGS:init create -c ${cfgFile} -t libero --exit --colorterm ${COLORTERM}" \
	LOGFILE:prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log

libero_build: config
	libero SCRIPT:./fwk/src/main.tcl \
	"SCRIPT_ARGS:init build -c ${cfgFile} -t libero --exit --colorterm ${COLORTERM}" \
	LOGFILE:prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log

libero_postbuild: config
	libero SCRIPT:./fwk/src/main.tcl \
	"SCRIPT_ARGS:init postbuild -c ${cfgFile} -t libero --exit --colorterm ${COLORTERM}" \
	LOGFILE:prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log

libero_sim: config
	libero SCRIPT:./fwk/src/main.tcl \
	"SCRIPT_ARGS:init simulate -c ${cfgFile} -t libero --exit --colorterm ${COLORTERM}" \
	LOGFILE:prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log

libero_gui: config
	libero $(ProjectFolder)/${ProjectName}_${ProjectConf}.prjx

libero_map: config
	libero SCRIPT:./fwk/src/main.tcl \
	"SCRIPT_ARGS:init addr -c ${cfgFile} -t libero -a $(AddrType) --exit --colorterm ${COLORTERM}" \
	LOGFILE:prj/${ProjectName}_${ProjectConf}/${ProjectName}_${ProjectConf}.log

libero_clean:
	$(TCLSH) SCRIPT:./fwk/src/main.tcl "SCRIPT_ARGS:clean -c ${cfgFile} -t libero --exit --colorterm ${COLORTERM}"

# ----------------------------------------------------------------------------
# desyrdl

desyrdl_vhdl: config map
	$(TCLSH) ./fwk/src/main.tcl init addr -c ${cfgFile}  -t desyrdl -a vhdl  --colorterm ${COLORTERM}

# ----------------------------------------------------------------------------
# documentation targets
doc: config
	$(TCLSH) ./fwk/src/main.tcl init doc -dt "adoc pdf antora" -t doc -c ${cfgFile} --exit --colorterm ${COLORTERM}

doc_antora: config
	$(TCLSH) ./fwk/src/main.tcl init doc -dt antora -t doc -c ${cfgFile} --exit --colorterm ${COLORTERM}

doc_pdf: config
	$(TCLSH) ./fwk/src/main.tcl init doc -dt pdf -t doc -c ${cfgFile} --exit --colorterm ${COLORTERM}

doc_adoc: config
	$(TCLSH) ./fwk/src/main.tcl init doc -dt adoc -t doc -c ${cfgFile} --exit --colorterm ${COLORTERM}

doc_clean:
	$(TCLSH) ./fwk/src/main.tcl init clean -c ${cfgFile} -t doc --exit --colorterm ${COLORTERM}

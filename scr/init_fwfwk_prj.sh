#!/bin/bash


# create new repo
git init

# add submodule to repo

git submodule add -b master https://gitlab.msktools.desy.de/fpgafw/fwfwk.git ./fwk

# init submodule
git submodule update --init


# create template folder structure, and default files
mkdir cfg
mkdir doc
mkdir src
mkdir prj
mkdir tcl

if [ ! -f "doc/main.adoc" ]; then
    echo "= Docuemantion" > doc/main.adoc
fi

# Makefile
if [ ! -f "Makefile" ]; then
    echo "include fwk/Makefile" > Makefile
fi

if [ ! -f "cfg/default.cfg" ]; then
    # default project configuration with the main variables listed
    echo "# project default configuration" > cfg/default.cfg
    echo "ProjectName=$1" >> cfg/default.cfg
    echo "ProjectConf=default" >> cfg/default.cfg
    echo "ProjectTcl=tcl/project.tcl" >> cfg/default.cfg
    echo "AddrType=" >> cfg/default.cfg
    echo "ToolType=" >> cfg/default.cfg
fi

# default project tcl
if [ ! -f "tcl/project.tcl" ]; then
    echo "proc init {} {" > tcl/project.tcl
    echo "  # addSrcModule <ModuleName> <ModuleTclPath>" >> tcl/project.tcl
    echo "}" >> tcl/project.tcl
    echo "proc setAddressSpace {} {}" >> tcl/project.tcl
    echo "proc setSources {} {}" >> tcl/project.tcl
fi

echo "------------------------------------------------------------"
echo "Initialized firmware framework project with basic structure."
echo "Set default configuration variables in cfg/default.cfg"
echo "and add module sources in tcl/project.tcl"
echo "------------------------------------------------------------"

#!/usr/bin/env bash

set -euo pipefail

echo "------------------------------------------------------------"
echo "INFO: Creating a common module directory structure with module.tcl under a user specified location"
echo "------------------------------------------------------------"

if [ "$#" -ne 1 ]; then
    echo "ERROR: Illegal number of parameters, provide module path as argument" >&2
    echo "Usage: $0 ./src/moduleName" >&2
    exit 1
fi

MODULE_PATH="$1"
MODULE_NAME="$(basename "$MODULE_PATH")"
TEMPLATE_DIR="fwk/tpl"

echo "INFO: Initializing module location at: $MODULE_PATH"
read -r -p "Press enter to continue..."

mkdir -p "${MODULE_PATH}"/{doc,hdl,sim,tcl}

if [ ! -f "${MODULE_PATH}/doc/main.adoc" ]; then
    echo "= ${MODULE_NAME} Documentation" > "${MODULE_PATH}/doc/main.adoc"
fi

if [ ! -f "${MODULE_PATH}/tcl/module.tcl" ]; then
    cp "${TEMPLATE_DIR}/tpl_module.tcl" "${MODULE_PATH}/tcl/module.tcl"
fi

# Bug fix: Target check and copy destination now match
if [ ! -f "${MODULE_PATH}/hdl/module_top.vhd" ]; then
    cp "${TEMPLATE_DIR}/tpl_module_top.vhd" "${MODULE_PATH}/hdl/module_top.vhd"
fi

echo "------------------------------------------------------------"
echo "INFO: Initialized a template module with basic structure"
echo "------------------------------------------------------------"
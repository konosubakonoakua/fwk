#!/bin/bash


if [ $# -lt 2 ]; then
    echo "Script creates default structure of the source module."
    echo "Illegal number of parameters, provide module path as argument"
    echo "> add_module.sh <GitRepo> <ModulePath> <branch*optional>"
    exit
fi

GitRepo=$1
ModulePath=$2

echo "# Adding git submodule..."
if [ $# -lt 3 ]; then
    git submodule add $GitRepo $ModulePath
    git submodule update --init
else
    git submodule add $GitRepo $ModulePath
    git submodule update --init
fi

# TODO:
# check if dependency already exist and check version,
# report eventual conflicts

echo "# Adding module dependencies..."
if [ -f "$ModulePath/dependencies" ]; then
    while IFS= read -r line; do
        readarray -d , -t stringarray <<< "$line"
        Path=${stringarray[0]}
        Repo=${stringarray[1]}
        Branch=${stringarray[2]}
        if [ $Branch == "" ]; then
            echo "git submodule add $Repo $Path"
        else
            echo "git submodule add -b $Branch $Repo $Path"
        fi

    done < $ModulePath/dependencies
    git submodule update --init
else
    echo "No $ModulePath/dependencies file found"
fi




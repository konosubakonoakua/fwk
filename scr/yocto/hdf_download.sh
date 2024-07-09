#!/bin/bash

if [ -z "$1" ]; then
    JENKINS_INSTANCE="https://jenkins-fw.msktools.desy.de"
else
    JENKINS_INSTANCE="${1}"
fi

set -eu

TMPFILE=$(mktemp)
PWD=$(pwd)

JENKINS_JOB_URL=$(sed -nE "s/.*upstream:[[:space:]]*'([^']*)'.*/\1/p" ${PWD}/Jenkinsfile.yocto | sed 's,/,/job/,g')
JENKINS_JOB_BRANCH="main"
JENKINS_ART_URL="${JENKINS_INSTANCE}${JENKINS_JOB_URL}${JENKINS_JOB_BRANCH}/lastSuccessfulBuild/artifact/*zip*/archive.zip" 

wget "${JENKINS_ART_URL}" -O ${TMPFILE}
unzip -d ${PWD} ${TMPFILE}
rm ${TMPFILE}

mkdir -p ${PWD}/out
mv ${PWD}/archive/out/* ${PWD}/out

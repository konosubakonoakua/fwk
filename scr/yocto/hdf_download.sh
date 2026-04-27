#!/bin/bash

while [ 1 ]; do
    case $1 in
        "--instance")
            shift
            JENKINS_INSTANCE="$1"
            shift
            ;;
        "--branch")
            shift
            JENKINS_JOB_BRANCH="$1"
            shift
            ;;
        *)
            break
            ;;
    esac
done

if [ -z "${JENKINS_INSTANCE}" ]; then
    JENKINS_INSTANCE="https://jenkins-fw.msktools.desy.de"
fi

# If branch is not specified, try to obtain it from Jenkinsfile
if [ -z "${JENKINS_JOB_BRANCH}" ]; then
    JENKINS_JOB_BRANCH=$(sed -nE "s/.*upstream_branch:[[:space:]]*'([^']*)'.*/\1/p" ./Jenkinsfile.yocto)
fi

# If branch is still not found, just use the currently checked out branch
if [ -z "${JENKINS_JOB_BRANCH}" ]; then
    JENKINS_JOB_BRANCH="$(git rev-parse --abbrev-ref HEAD)"
fi

set -eu

TMPFILE=$(mktemp)

JENKINS_JOB_URL=$(sed -nE "s/.*upstream:[[:space:]]*'([^']*)'.*/\1/p" ./Jenkinsfile.yocto | sed 's,/,/job/,g')
if [ -z "${JENKINS_JOB_URL}" ]; then
    echo "Jenkins job URL not found, please check Jenkinsfile.yocto"
    exit 1
fi

JENKINS_ART_URL="${JENKINS_INSTANCE}${JENKINS_JOB_URL}${JENKINS_JOB_BRANCH}/lastSuccessfulBuild/artifact/*zip*/archive.zip"

wget "${JENKINS_ART_URL}" -O ${TMPFILE}

TMPDIR=$(mktemp -d)
unzip -d ${TMPDIR} ${TMPFILE}
rm ${TMPFILE}

mkdir -p ./out
rsync -ah --remove-source-files ${TMPDIR}/archive/out/ ./out/

rm ${TMPDIR} -rf

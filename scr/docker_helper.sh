#!/bin/bash

# Docker/Podman helper script. If we're running podman-docker
# (i.e. /usr/bin/docker is a CLI wrapper for Podman)
# then we need to jump through extra hoops, mainly:
#   - chowning the source tree before Podman invocation
#   - adjusting the command line options
#   - chowning the source tree back after Podman has run
#
# See also:
# https://www.tutorialworks.com/podman-rootless-volumes/
# https://www.redhat.com/en/blog/rootless-podman-makes-sense
#
echo "checking docker installation..."
if docker --version | grep -q podman; then
    echo Podman detected
    DOCKER_IS_PODMAN=1
else
    echo Docker detected
    DOCKER_IS_PODMAN=0
fi

# Prepare for Podman
if [ "${DOCKER_IS_PODMAN}" -ne 0 ]; then
    echo "Chowning the project tree for Podman rootless mapped UIDs"
    # Note that until the cleanup step (where project files are chowned back),
    # the user on the host system typically can't modify any project files
    podman unshare chown -R $(id -u):$(id -g) ${FWK_TOPDIR}
else
    # For rootful Docker, ensure that the same UIDs are used between host and container
    DOCKER_USERNS="--userns=host"
fi

if [ "${CI}" != "true" ]; then
    DOCKER_INT="-it"
fi

if [ -n "${SSH_AUTH_SOCK}" ]; then
    DOCKER_SSH_AUTH="-v ${SSH_AUTH_SOCK}:${SSH_AUTH_SOCK}:Z -e SSH_AUTH_SOCK"
fi

YOCTO_DOWNLOADS_CACHE="${HOME}/.fwk/cache/yocto/downloads"
YOCTO_SSTATE_CACHE="${HOME}/.fwk/cache/yocto/sstate-cache"
YOCTO_CACHE_ARGS=""

# Global file caching
if [ "${FWK_YOCTO_USE_LOCAL_CACHE}" == "true" ]; then

    # Create directories if not existent
    mkdir -p "${YOCTO_DOWNLOADS_CACHE}"
    mkdir -p "${YOCTO_SSTATE_CACHE}"

    # Downloads and sstate-cache is writable by everyone.
    chmod ag+rw "${YOCTO_DOWNLOADS_CACHE}"
    chmod ag+rw "${YOCTO_SSTATE_CACHE}"

    # Default permissions for new files in cache directories
    setfacl -d -m u::rwX,g::rwX,o::rwX "${YOCTO_DOWNLOADS_CACHE}"
    setfacl -d -m u::rwX,g::rwX,o::rwX "${YOCTO_SSTATE_CACHE}"
    YOCTO_CACHE_ARGS="-v ${YOCTO_DOWNLOADS_CACHE}:/cache/downloads:rw \
                      -v ${YOCTO_SSTATE_CACHE}:/cache/sstate-cache:rw"
fi

DOCKER_ARGS="run --rm \
-v ${FWK_TOPDIR}:${FWK_TOPDIR}:Z \
-v ${HOME}/.ssh:/home/${USERNAME}/.ssh:Z \
-v /etc/ssh:/etc/ssh:Z \
-v /tmp/.X11-unix:/tmp/.X11-unix:rw \
${YOCTO_CACHE_ARGS} \
${DOCKER_USERNS} \
${DOCKER_SSH_AUTH} \
-e DISPLAY=${DISPLAY} \
-w ${FWK_TOPDIR} \
${DOCKER_INT} \
${FWK_DOCKER_EXTRA_ARGS} \
docker.io/fwfwk/yocto:${FWK_YOCTO_RELEASE_TAG} \
--source ${FWK_YOCTO_DIR}/bitbake_env.sh \
--create-user \
--uid ${UID} \
--user ${USERNAME} \
--gid ${GID} \
--group ${GROUPNAME} \
"

echo docker ${DOCKER_ARGS} $@
docker ${DOCKER_ARGS} $@

DOCKER_RESULT=$?

# Cleanup after Docker
if [ "${DOCKER_IS_PODMAN}" -ne 0 ]; then
    echo "Chowning the project tree back to host UIDs"
    # Note that until the cleanup step (where project files are chowned back),
    # the user on the host system typically can't modify any project files
    podman unshare chown -R 0:0 ${FWK_TOPDIR}
fi

exit ${DOCKER_RESULT}


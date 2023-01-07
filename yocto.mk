# part of the FWK
# Makfeile for Yocto integration using docker image fwfwk/yocto:{release}

# -------------------------------------------------
# default variable values
FWK_YOCTO_SRC?=${FWK_TOPDIR}src/yocto/
FWK_YOCTO_DIR?=${FWK_TOPDIR}prj/yocto/
FWK_YOCTO_BUILD_DIR?=${FWK_YOCTO_DIR}/build

FWK_YOCTO_PRE_CFG?=${FWK_TOPDIR}cfg/yocto_pre.conf
FWK_YOCTO_POST_CFG?=${FWK_TOPDIR}cfg/yocto_post.conf

FWK_YOCTO_DL_DIR?=${FWK_YOCTO_DIR}downloads
FWK_YOCTO_SSTATE_DIR?=${FWK_YOCTO_DIR}sstate-cache

FWK_YOCTO_PRSERV_HOST?="localhost:0"
# -------------------------------------------------

# -------------------------------------------------
# docker

# current user information
UID=$(shell id -u)
GID=$(shell id -g)
USERNAME=$(shell id -u -n)
GROUPNAME=$(shell id -g -n)

# docker command
DOCKER_YOCTO := docker run --rm \
-v ${FWK_TOPDIR}:${FWK_TOPDIR} \
-v ${FWK_YOCTO_DL_DIR}:${FWK_YOCTO_DL_DIR} \
-v ${FWK_YOCTO_SSTATE_DIR}:${FWK_YOCTO_SSTATE_DIR} \
-w ${FWK_TOPDIR} \
-e TEMPLATECONF=${FWK_YOCTO_TEMPLATECONF} \
-e MACHINE=${FWK_YOCTO_MACHINE} \
-i fwfwk/yocto:$(FWK_YOCTO_RELEASE_TAG) \
--source $(FWK_YOCTO_DIR)/bitbake_env.sh \
--create-user \
--uid ${UID} \
--user ${USERNAME} \
--gid ${GID} \
--group ${GROUPNAME}

# docker command
DOCKER_YOCTO_TTY := docker run --rm \
-v ${FWK_TOPDIR}:${FWK_TOPDIR} \
-v ${FWK_YOCTO_DL_DIR}:${FWK_YOCTO_DL_DIR} \
-v ${FWK_YOCTO_SSTATE_DIR}:${FWK_YOCTO_SSTATE_DIR} \
-w ${FWK_TOPDIR} \
-e TEMPLATECONF=${FWK_YOCTO_TEMPLATECONF} \
-e MACHINE=${FWK_YOCTO_MACHINE} \
-it fwfwk/yocto:$(FWK_YOCTO_RELEASE_TAG) \
--source $(FWK_YOCTO_DIR)/bitbake_env.sh \
--create-user \
--uid ${UID} \
--user ${USERNAME} \
--gid ${GID} \
--group ${GROUPNAME}

# -------------------------------------------------
.PHONY: yocto yocto_init yocto_bbapend yocto_build $(FWK_YOCTO_BBAPEND)

# -------------------------------------------------
# create bitbake function with config
# create post config from ENV FWK variables
yocto_init:
  ifeq (, $(shell docker image inspect --format=" " fwfwk/yocto:$(FWK_YOCTO_RELEASE_TAG)))
	@exit 1
  endif

	@mkdir -p prj/yocto
	@echo "# exported config from FWK makefile" > $(FWK_YOCTO_DIR)local_pre.conf

	@echo "# exported config from FWK makefile" > $(FWK_YOCTO_DIR)local_post.conf
	@echo "DL_DIR=\"${FWK_YOCTO_DL_DIR}\"" >> $(FWK_YOCTO_DIR)local_post.conf
	@echo "SSTATE_DIR=\"${FWK_YOCTO_SSTATE_DIR}\"" >> $(FWK_YOCTO_DIR)local_post.conf
	@echo "PRSERV_HOST=\"${FWK_YOCTO_PRSERV_HOST}\"" >> $(FWK_YOCTO_DIR)local_post.conf

	@echo "HDF_BASE=\"${FWK_HDF_BASE}\"" >> $(FWK_YOCTO_DIR)local_post.conf
	@echo "HDF_PATH=\"${FWK_HDF_PATH}\"" >> $(FWK_YOCTO_DIR)local_post.conf

	@echo "# bitbake enviroment" > $(FWK_YOCTO_DIR)bitbake_env.sh
	@echo "function bitbake() { command bitbake \\" > $(FWK_YOCTO_DIR)bitbake_env.sh
	@echo "--read ${FWK_YOCTO_PRE_CFG} \\" >> $(FWK_YOCTO_DIR)bitbake_env.sh
	@echo "--postread ${FWK_YOCTO_POST_CFG}  \\" >> $(FWK_YOCTO_DIR)bitbake_env.sh
	@echo "--read $(FWK_YOCTO_DIR)local_pre.conf \\" >> $(FWK_YOCTO_DIR)bitbake_env.sh
	@echo "--postread $(FWK_YOCTO_DIR)local_post.conf  \$$@; };" >> $(FWK_YOCTO_DIR)bitbake_env.sh
	@echo "export -f bitbake" >> $(FWK_YOCTO_DIR)bitbake_env.sh
	@echo "export HISTFILE=$(FWK_YOCTO_BUILD_DIR).bash_history" >> $(FWK_YOCTO_DIR)bitbake_env.sh
	@echo "source $(FWK_YOCTO_INIT_BUILD_ENV) $(FWK_YOCTO_BUILD_DIR)" >> $(FWK_YOCTO_DIR)bitbake_env.sh

yocto: yocto_init
	@mkdir -p $(FWK_YOCTO_SRC)
	@mkdir -p out/${ProjectConf}
	cd $(FWK_YOCTO_SRC) && \
	repo init -u $(FWK_YOCTO_MANIFEST_REPO) -m $(FWK_YOCTO_MANIFEST_FILE) -b ${FWK_YOCTO_RELEASE_TAG} && \
	repo sync

yocto_bbapend: $(FWK_YOCTO_BBAPEND)

$(FWK_YOCTO_BBAPEND):
	$(DOCKER_YOCTO) bitbake-layers add-layer $@

yocto_build: yocto_init yocto_bbapend
	$(DOCKER_YOCTO) bitbake $(FWK_YOCTO_IMAGE)
	$(DOCKER_YOCTO) bitbake package-index

yocto_bash: yocto_init
	$(DOCKER_YOCTO_TTY) bash

yocto_cleanall: yocto_init
	$(DOCKER_YOCTO) bitbake $(FWK_YOCTO_IMAGE) -c cleanall

yocto_clean:
	rm -rf $(FWK_YOCTO_BUILD_DIR)

yocto_sdk: yocto_init
		$(DOCKER_YOCTO) bitbake $(FWK_YOCTO_IMAGE) -c populate_sdk

yocto_sdk_ext: yocto_init
		$(DOCKER_YOCTO) bitbake $(FWK_YOCTO_IMAGE) -c populate_sdk_ext


# part of the FWK
# Makfeile for Yocto integration using docker image fwfwk/yocto:{release}

# default variable values
FWK_YOCTO_SRC?=${FWK_TOPDIR}/src/yocto
FWK_YOCTO_DIR?=${FWK_TOPDIR}/prj/yocto
FWK_YOCTO_BUILD_DIR?=${FWK_YOCTO_DIR}/build

FWK_YOCTO_INIT_BUILD_ENV?=${FWK_YOCTO_SRC}/poky/oe-init-build-env
FWK_YOCTO_OE_TERMINAL?="tmux"
FWK_YOCTO_POST_CFG?=${FWK_TOPDIR}/cfg/yocto_post.conf
FWK_YOCTO_SITE_CFG?=${FWK_TOPDIR}/cfg/yocto_site.conf

# List of FWK_YOCTO_* keys that do not get propagated to local.conf
BLACKLIST_KEYS := BUILD_DIR MANIFEST_FILE MANIFEST_REPO INIT_BUILD_ENV TEMPLATECONF IMAGE RELEASE_TAG DIR SRC WIC_XZ_OPT
BLACKLIST_PATTERN := $(shell echo "$(foreach key,$(BLACKLIST_KEYS),^FWK_YOCTO_$(key)=)" | sed 's/ /|/g')

FWK_YOCTO_WIC_XZ_OPT?="--threads=0 -6"
# -------------------------------------------------

# -------------------------------------------------
# docker

# current user information
UID=$(shell id -u)
GID=$(shell id -g)
USERNAME=$(shell id -u -n)
GROUPNAME=$(shell id -g -n)

# set tty for docker if not CI
ifneq (${CI},true)
DOCKER_INT="-it"
endif

ifeq (${FWK_YOCTO_DOCKER_USE},false)
YOCTO_ENV:=source $(FWK_YOCTO_DIR)/bitbake_env.sh &&
else
# docker command
YOCTO_ENV := docker run --rm \
-v ${FWK_TOPDIR}:${FWK_TOPDIR} \
-v ${HOME}/.ssh:/home/${USERNAME}/.ssh \
-v ${FWK_YOCTO_DL_DIR}:${FWK_YOCTO_DL_DIR} \
-v ${FWK_YOCTO_SSTATE_DIR}:${FWK_YOCTO_SSTATE_DIR} \
-v /tmp/.X11-unix:/tmp/.X11-unix:rw \
-v ${SSH_AUTH_SOCK}:${SSH_AUTH_SOCK} \
-e DISPLAY=$(DISPLAY) \
-e SSH_AUTH_SOCK \
-w ${FWK_TOPDIR} \
${DOCKER_INT} fwfwk/yocto:$(FWK_YOCTO_RELEASE_TAG) \
--source $(FWK_YOCTO_DIR)/bitbake_env.sh \
--create-user \
--uid ${UID} \
--user ${USERNAME} \
--gid ${GID} \
--group ${GROUPNAME}
endif

# -------------------------------------------------
.PHONY: yocto yocto_env yocto_bbappend yocto_build $(FWK_YOCTO_BBAPEND)

# -------------------------------------------------
# create bitbake function with config
# create post config from ENV FWK variables
yocto_env:
	@mkdir -p $(FWK_YOCTO_DIR)
	@echo "export HISTFILE=$(FWK_YOCTO_BUILD_DIR)/.bash_history" > $(FWK_YOCTO_DIR)/bitbake_env.sh
	@echo "export TEMPLATECONF=${FWK_YOCTO_TEMPLATECONF}" >> $(FWK_YOCTO_DIR)/bitbake_env.sh
	@echo "export XZ_DEFAULTS=\"${FWK_YOCTO_WIC_XZ_OPT}\"" >> $(FWK_YOCTO_DIR)/bitbake_env.sh
	@echo "source $(FWK_YOCTO_INIT_BUILD_ENV) $(FWK_YOCTO_BUILD_DIR)" >> $(FWK_YOCTO_DIR)/bitbake_env.sh

yocto: yocto_env
	@mkdir -p $(FWK_YOCTO_SRC)
	@mkdir -p out/${ProjectConf}
	@mkdir -p $(FWK_YOCTO_BUILD_DIR)/conf
	cd $(FWK_YOCTO_SRC) && \
	repo init -u $(FWK_YOCTO_MANIFEST_REPO) -m $(FWK_YOCTO_MANIFEST_FILE) -b ${FWK_YOCTO_RELEASE_TAG} && \
	repo sync
	@cp $(FWK_YOCTO_TEMPLATECONF)/local.conf.sample $(FWK_YOCTO_BUILD_DIR)/conf/local.conf
	@echo "# exported config from FWK makefile; !DO NOT EDIT!" >> $(FWK_YOCTO_BUILD_DIR)/conf/local.conf
	@for assign in $$(env | grep "^FWK_YOCTO_" | grep -vE "$(BLACKLIST_PATTERN)"); do \
		key=$$(echo $$assign | cut -d= -f1 | cut -d_ -f3-); \
		value=$$(echo $$assign | cut -d= -f2-); \
		value=$$(echo $$value | sed -e 's/^"//' -e 's/"$$//'); \
		echo $$key=\"$$value\"; \
	done >> $(FWK_YOCTO_BUILD_DIR)/conf/local.conf
	@cat $(FWK_YOCTO_POST_CFG) >> $(FWK_YOCTO_BUILD_DIR)/conf/local.conf
	@cp $(FWK_YOCTO_SITE_CFG) $(FWK_YOCTO_BUILD_DIR)/conf/site.conf

yocto_bbappend: $(FWK_YOCTO_BBAPPEND)

$(FWK_YOCTO_BBAPPEND):
	$(YOCTO_ENV) bitbake-layers add-layer $@

yocto_build: yocto_env yocto_bbappend
	$(YOCTO_ENV) bitbake $(FWK_YOCTO_IMAGE)
	$(YOCTO_ENV) bitbake package-index

yocto_bash: yocto_env
	$(YOCTO_ENV) bash

yocto_cleanall: yocto_env
	$(YOCTO_ENV) bitbake $(FWK_YOCTO_IMAGE) -c cleanall

yocto_clean:
	rm -rf $(FWK_YOCTO_BUILD_DIR)

yocto_sdk: yocto_env
	$(YOCTO_ENV) bitbake $(FWK_YOCTO_IMAGE) -c populate_sdk

yocto_sdk_ext: yocto_env
	$(YOCTO_ENV) bitbake $(FWK_YOCTO_IMAGE) -c populate_sdk_ext

yocto_sdcard: yocto_env
	$(YOCTO_ENV) IMAGE_FSTYPES="wic.xz" bitbake $(FWK_YOCTO_IMAGE)

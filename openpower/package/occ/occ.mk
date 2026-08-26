################################################################################
#
# occ for POWER9
#
################################################################################

OCC_VERSION = $(call qstrip,$(BR2_OCC_VERSION))
OCC_SITE = $(call github,open-power,occ,$(OCC_VERSION))

OCC_VERSION ?= $(if $(BR2_OPENPOWER_POWER9),$(OCC_VERSION_BRANCH_MASTER),$(OCC_VERSION_BRANCH_MASTER_P8))
OCC_SITE = https://gitlab.raptorengineering.com/openpower-firmware/common-cpu-ibm-power9/occ
OCC_SITE_METHOD = git
OCC_LICENSE = Apache-2.0

OCC_LICENSE_FILES = LICENSE

OCC_INSTALL_IMAGES = YES
OCC_INSTALL_TARGET = NO

OCC_STAGING_DIR = $(STAGING_DIR)/occ

OCC_IMAGE_BIN_PATH = obj/image.bin

OCC_DEPENDENCIES += host-binutils host-ppe42-gcc

ifeq ($(BR2_OCC_USE_ALTERNATE_GCC),y)
OCC_TARGET_CROSS = $(HOST_DIR)/alternate-toolchain/bin/$(GNU_TARGET_NAME)-
OCC_DEPENDENCIES += host-alternate-gcc
else
OCC_TARGET_CROSS = $(TARGET_CROSS)
OCC_DEPENDENCIES += host-binutils
endif

define OCC_APPLY_LOCAL_PATCHES
	if [ -d $(@D)/src ] && [ -d $(OCC_PKGDIR)/patches ] && [ ! -f $(@D)/.occ-local-patches-applied ]; then \
		for patch in $(OCC_PKGDIR)/patches/*.patch; do \
			if [ -f "$$patch" ]; then \
				echo "Applying OCC patch: $$patch"; \
				(cd $(@D) && patch -p0 < "$$patch") || exit 1; \
			fi; \
		done; \
		touch $(@D)/.occ-local-patches-applied; \
	fi
endef
OCC_PRE_BUILD_HOOKS += OCC_APPLY_LOCAL_PATCHES

define OCC_BUILD_CMDS
	# Build ppetools first: the 'all' target's image targets do not depend
	# on ppetools, and the ppetools binaries only depend on the obj/ppetools
	# directory (whose mtime changes whenever a file is added), so 'make all'
	# always relinks them in parallel with the image builds and races with
	# jobs that exec ppetracepp/tracepp. Build ppetools in its own make run,
	# then build only the images.
	if [ "$(BR2_OCC_GPU_BIN_BUILD)" == "y"  ]; then \
	    cd $(@D)/src && \
            make PPE_TOOL_PATH=$(PPE42_GCC_BIN) OCC_OP_BUILD=1 CROSS_PREFIX=$(OCC_TARGET_CROSS) LD_LIBRARY_PATH=$(HOST_DIR)/usr/lib GPE1_BIN_IMAGE_PATH=$(STAGING_DIR)/hostboot_binaries/ OPOCC_GPU_SUPPORT=0 ppetools && \
            make PPE_TOOL_PATH=$(PPE42_GCC_BIN) OCC_OP_BUILD=1 CROSS_PREFIX=$(OCC_TARGET_CROSS) LD_LIBRARY_PATH=$(HOST_DIR)/usr/lib GPE1_BIN_IMAGE_PATH=$(STAGING_DIR)/hostboot_binaries/ OPOCC_GPU_SUPPORT=0 needed_images combineImage tracehash; \
	else \
            cd $(@D)/src && \
            make PPE_TOOL_PATH=$(PPE42_GCC_BIN) OCC_OP_BUILD=1 CROSS_PREFIX=$(OCC_TARGET_CROSS) LD_LIBRARY_PATH=$(HOST_DIR)/usr/lib ppetools && \
            make PPE_TOOL_PATH=$(PPE42_GCC_BIN) OCC_OP_BUILD=1 CROSS_PREFIX=$(OCC_TARGET_CROSS) LD_LIBRARY_PATH=$(HOST_DIR)/usr/lib needed_images combineImage tracehash; \
	fi;
endef
OCC_BUILD_CMDS ?= $(OCC_BUILD_CMDS_P9)

define OCC_INSTALL_IMAGES_CMDS
       mkdir -p $(STAGING_DIR)/occ
       cp $(@D)/$(OCC_IMAGE_BIN_PATH) $(OCC_STAGING_DIR)/$(BR2_OCC_BIN_FILENAME)
endef

$(eval $(generic-package))

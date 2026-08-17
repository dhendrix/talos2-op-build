################################################################################
#
# SBE
#
################################################################################

SBE_VERSION ?= f5dcee93d8016d8012379e812b3f82b80f568ead
SBE_SITE ?= https://gitlab.raptorengineering.com/openpower-firmware/common-cpu-ibm-power9/sbe
SBE_SITE_METHOD = git

SBE_LICENSE = Apache-2.0
SBE_DEPENDENCIES = host-ppe42-toolchain hcode

SBE_INSTALL_IMAGES = YES
SBE_INSTALL_TARGET = NO

SBE_POST_PATCH_HOOKS += SBE_FIX_PYTHON2_SHEBANG

define SBE_FIX_PYTHON2_SHEBANG
	$(call MESSAGE,"Fixing python2 shebangs in SBE source...")
	find $(@D)/src/build $(@D)/src/boot -name "*.py" -exec sed -i 's|#!/usr/bin/python2|#!/usr/bin/env python2|' {} +
endef

define SBE_BUILD_CMDS
	SBE_COMMIT_ID=$(SBE_VERSION) PERL5LIB=/home/user/perl5/lib/perl5 $(HOST_MAKE_ENV) $(MAKE) -C $(@D) \
                LD_LIBRARY_PATH=$(HOST_DIR)/usr/lib \
		CROSS_COMPILER_PATH=$(PPE42_GCC_BIN) \
		all
endef

define SBE_INSTALL_IMAGES_CMDS
	$(INSTALL) -D $(@D)/images/p9_ipl_build  $(HOST_DIR)/usr/bin/
	python2 $(@D)/src/build/sbeOpDistribute.py --sbe_binary_dir=$(STAGING_DIR)/sbe_binaries --img_dir=$(@D)/images --sbe_binary_filename $(BR2_HOSTBOOT_BINARY_SBE_FILENAME)
	cp $(@D)/src/build/sbeOpDistribute.py $(STAGING_DIR)/sbe_binaries/
endef

$(eval $(generic-package))

################################################################################
#
# expat
#
################################################################################

EXPAT_VERSION = 2.11.0
EXPAT_SITE = https://github.com/libexpat/libexpat/releases/download/R_$(subst .,_,$(EXPAT_VERSION))
EXPAT_SOURCE = expat-$(EXPAT_VERSION).tar.xz
EXPAT_INSTALL_STAGING = YES
EXPAT_DEPENDENCIES = host-pkgconf
HOST_EXPAT_DEPENDENCIES = host-pkgconf
EXPAT_LICENSE = MIT
EXPAT_LICENSE_FILES = COPYING

EXPAT_CONF_OPTS = --without-docbook --without-tests --without-examples
HOST_EXPAT_CONF_OPTS = --without-docbook --without-tests --without-examples

$(eval $(autotools-package))
$(eval $(host-autotools-package))

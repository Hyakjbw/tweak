THEOS_PACKAGE_SCHEME = roothide
TARGET := iphone:clang:latest:16.0
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = gameboost
gameboost_FILES = Tweak.x
gameboost_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Helper gameboostprefs

include $(THEOS_MAKE_PATH)/aggregate.mk

TARGET := iphone:clang:latest:16.0
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = gameboostprefs

gameboostprefs_FILES = GBPRootListController.m
gameboostprefs_FRAMEWORKS = UIKit
gameboostprefs_PRIVATE_FRAMEWORKS = Preferences
gameboostprefs_INSTALL_PATH = /Library/PreferenceBundles
gameboostprefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk

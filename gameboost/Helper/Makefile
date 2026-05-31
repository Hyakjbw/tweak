TARGET := iphone:clang:latest:16.0
ARCHS = arm64 arm64e
include $(THEOS)/makefiles/common.mk

TOOL_NAME = gameboosthelper
gameboosthelper_FILES = main.c
gameboosthelper_CODESIGN_FLAGS = -Sentitlements.plist
gameboosthelper_INSTALL_PATH = /usr/bin

include $(THEOS_MAKE_PATH)/tool.mk

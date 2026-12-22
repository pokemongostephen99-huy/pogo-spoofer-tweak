TARGET = iphone:clang:16.5:15.0
ARCHS = arm64

THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = pogo-spoofer
pogo-spoofer_FILES = Tweak.x

LDFLAGS += -ldl

include $(THEOS_MAKE_PATH)/tweak.mk

TARGET := iphone:clang:latest:14.0
ARCHS  := arm64 arm64e
INSTALL_TARGET_PROCESSES = ValiantHearts

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = VHUnlock
VHUnlock_FILES = Tweak.xm
VHUnlock_CFLAGS = -fobjc-arc -O2 -Wall -Wl,-undefined,dynamic_lookup
VHUnlock_FRAMEWORKS = Foundation UIKit
VHUnlock_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk

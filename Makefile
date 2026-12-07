TARGET := iphone:clang:latest:14.0
ARCHS  := arm64 arm64e
INSTALL_TARGET_PROCESSES = ValiantHearts

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = vhunlock
vhunlock_FILES = Tweak.xm
vhunlock_CFLAGS = -fobjc-arc -O2 -Wall
vhunlock_FRAMEWORKS = Foundation UIKit StoreKit
vhunlock_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk

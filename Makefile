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

# Đoạn này sẽ tự động tạo file Filter khi build mà không cần file plist
$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/VHUnlock.plist:
	@mkdir -p $(dir $@)
	@echo '{"Filter":{"Bundles":["com.ubisoft.adventure.valiant-hearts","com.ubisoft.valianthearts","com.ubisoft.valianthearts.paid"]}}' > $@

internal-tweak-stage_:: $(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/VHUnlock.plist

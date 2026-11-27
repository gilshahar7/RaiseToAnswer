TARGET := iphone:clang:16.5:15.0
ARCHS = arm64 arm64e

THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = RaiseToAnswer

RaiseToAnswer_FILES = RTASettings.m RTAHaptics.m InCallService.x SpringBoard.x
RaiseToAnswer_CFLAGS = -fobjc-arc
RaiseToAnswer_FRAMEWORKS = UIKit AudioToolbox

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += prefs

include $(THEOS_MAKE_PATH)/aggregate.mk

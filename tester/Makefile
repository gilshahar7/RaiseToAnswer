TARGET := iphone:clang:16.5:15.0
ARCHS = arm64

THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = RTACallTester

RTACallTester_FILES = main.m
RTACallTester_FRAMEWORKS = UIKit CallKit
RTACallTester_CFLAGS = -fobjc-arc
# callservicesd looks the caller up in LaunchServices by its code signing
# identifier, which ldid otherwise derives from the binary name.
RTACallTester_CODESIGN_FLAGS = -Sentitlements.plist -Icom.gilshahar7.rtacalltester

include $(THEOS_MAKE_PATH)/application.mk

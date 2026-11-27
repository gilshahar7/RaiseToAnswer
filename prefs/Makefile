ARCHS = arm64 arm64e
# Pinned rather than "latest": latest resolves to Xcode's SDK, which ships no
# private framework stubs, so -framework Preferences fails to link.
TARGET := iphone:clang:16.5:15.0

THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = RaiseToAnswerPrefs

RaiseToAnswerPrefs_FILES = RTARootListController.m ../RTASettings.m ../RTAHaptics.m
RaiseToAnswerPrefs_INSTALL_PATH = /Library/PreferenceBundles
RaiseToAnswerPrefs_FRAMEWORKS = UIKit AudioToolbox
RaiseToAnswerPrefs_PRIVATE_FRAMEWORKS = Preferences
RaiseToAnswerPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk

internal-stage::
	$(ECHO_NOTHING)mkdir -p "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences"$(ECHO_END)
	$(ECHO_NOTHING)cp entry.plist "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/RaiseToAnswer.plist"$(ECHO_END)

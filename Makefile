THEOS_PACKAGE_SCHEME = rootless
TARGET := iphone:clang:latest:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = FakeCallDemo

FakeCallDemo_FILES = Tweak.x
FakeCallDemo_FRAMEWORKS = UIKit CallKit AVFoundation
FakeCallDemo_CFLAGS = -fobjc-arc -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/tweak.mk

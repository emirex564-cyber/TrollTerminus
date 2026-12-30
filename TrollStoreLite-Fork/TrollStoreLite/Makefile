TARGET := iphone:clang:16.5:14.0
INSTALL_TARGET_PROCESSES = TrollStoreLite
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = TrollStoreLite

# iOS 26/27: the PSListController / Preferences.framework settings screens were replaced
# with native UIKit controllers, so Preferences is no longer linked at all.
TrollStoreLite_FILES = $(filter-out ../TrollStore/TSSettingsAdvancedListController.m ../TrollStore/TSDonateListController.m,$(wildcard ../TrollStore/*.m)) $(filter-out ../Shared/TSListControllerShared.m,$(wildcard ../Shared/*.m))
TrollStoreLite_FRAMEWORKS = UIKit CoreGraphics CoreServices CoreTelephony
TrollStoreLite_PRIVATE_FRAMEWORKS = MobileIcons MobileContainerManager
TrollStoreLite_LIBRARIES = archive
TrollStoreLite_CFLAGS = -fobjc-arc -I../Shared -I$(shell brew --prefix)/opt/libarchive/include -DTROLLSTORE_LITE
TrollStoreLite_CODESIGN_FLAGS = -Sentitlements.plist

include $(THEOS_MAKE_PATH)/application.mk

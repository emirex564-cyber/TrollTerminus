TARGET := iphone:clang:16.5:14.0
INSTALL_TARGET_PROCESSES = TrollStoreLite
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = TrollStoreLite

# iOS 27 rewrite:
#  - no Preferences.framework (old PSListController settings removed)
#  - no MobileIcons / MobileContainerManager / CoreTelephony link dependencies:
#    those private symbols are resolved at runtime (dlsym / NSClassFromString)
#    so a framework Apple moved in iOS 27 cannot stop the app at launch.
TrollStoreLite_FILES = $(filter-out ../TrollStore/TSSettingsAdvancedListController.m ../TrollStore/TSDonateListController.m,$(wildcard ../TrollStore/*.m)) $(filter-out ../Shared/TSListControllerShared.m,$(wildcard ../Shared/*.m))
TrollStoreLite_FRAMEWORKS = UIKit CoreGraphics CoreServices
TrollStoreLite_LIBRARIES = archive
TrollStoreLite_CFLAGS = -fobjc-arc -I../Shared -I$(shell brew --prefix)/opt/libarchive/include -DTROLLSTORE_LITE
TrollStoreLite_CODESIGN_FLAGS = -Sentitlements.plist

include $(THEOS_MAKE_PATH)/application.mk

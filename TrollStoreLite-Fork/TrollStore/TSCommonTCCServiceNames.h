//
//  TSCommonTCCServiceNames.h
//  IPAInfo
//
//  Created by Luke Noble on 30.10.22.
//

#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

static NSDictionary* TSCCommonTCCServices(void)
{
    static NSDictionary *d;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        d = @{
    @"kTCCServicePhotos": @"Photo Library",
    @"kTCCServicePhotosAdd": @"Photo Library (Add)",
    @"kTCCServiceCamera": @"Camera",
    @"kTCCServiceMicrophone": @"Microphone",
    @"kTCCServiceAddressBook": @"Contacts",
    @"kTCCServiceCalendar": @"Calendars",
    @"kTCCServiceReminders": @"Reminders",
    @"kTCCServiceWillow": @"HomeKit",
    @"kTCCServiceGameCenterFriends": @"Game Center Friends",
    @"kTCCServiceExposureNotification": @"Exposure Notifications",
    @"kTCCServiceFocusStatus": @"Focus Status",
    @"kTCCServiceUserTracking": @"User Tracking",
    @"kTCCServiceFaceID": @"Face ID",
    @"kTCCServiceMediaLibrary": @"Apple Media Library",
    @"kTCCServiceMotion": @"Motion Sensors",
    @"kTCCServiceNearbyInteraction": @"Nearby Device Interaction",
    @"kTCCServiceBluetoothAlways": @"Bluetooth (Always)",
    @"kTCCServiceBluetoothWhileInUse": @"Bluetooth (While In Use)",
    @"kTCCServiceBluetoothPeripheral": @"Bluetooth (Peripherals)",
    @"kTCCServiceLocation": @"Location"
};
    });
    return d;
}

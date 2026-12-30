#import <Foundation/Foundation.h>
#import "TSAppDelegate.h"
#import "TSUtil.h"

NSUserDefaults* trollStoreUserDefaults(void)
{
	return [[NSUserDefaults alloc] initWithSuiteName:[NSHomeDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"Library/Preferences/%@.plist", APP_ID]]];
}

void TSLLaunchLog(NSString* message)
{
	@autoreleasepool {
		static NSString* logPath = nil;
		if (!logPath) logPath = @"/var/mobile/Library/Preferences/tslite-launch.log";
		NSString* existing = [NSString stringWithContentsOfFile:logPath encoding:NSUTF8StringEncoding error:nil] ?: @"";
		if (existing.length > 4000) existing = [existing substringFromIndex:existing.length - 4000];
		NSDateFormatter* fmt = [NSDateFormatter new];
		fmt.dateFormat = @"HH:mm:ss";
		NSString* line = [NSString stringWithFormat:@"[%@] %@\n", [fmt stringFromDate:[NSDate date]], message ?: @""];
		[[existing stringByAppendingString:line] writeToFile:logPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
	}
}

int main(int argc, char *argv[]) {
	@autoreleasepool {
		TSLLaunchLog(@"main() entered");
		chineseWifiFixup();
		TSLLaunchLog(@"calling UIApplicationMain");
		return UIApplicationMain(argc, argv, nil, NSStringFromClass(TSAppDelegate.class));
	}
}

#import <UIKit/UIKit.h>

// Native UIKit settings screen for TrollStore Lite.
// (The old PSListController-based version depended on the private Preferences
// framework controllers, which are unreliable on iOS 26/27.)
@interface TSSettingsListController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@end

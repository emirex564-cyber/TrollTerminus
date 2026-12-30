#import <UIKit/UIKit.h>
#import "TSAppInfo.h"

// Detail screen for an app installed through TrollStore Lite:
// header card, info rows, actions and the entitlement summary.
@interface TSAppDetailViewController : UITableViewController

- (instancetype)initWithAppInfo:(TSAppInfo*)appInfo;

@end

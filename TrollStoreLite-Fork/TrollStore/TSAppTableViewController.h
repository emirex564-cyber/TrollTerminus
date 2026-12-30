#import <UIKit/UIKit.h>
#import "TSAppInfo.h"
#import <CoreServices.h>

// TrollStore Lite - iOS 27 rewrite.
// Inset-grouped app list with a header, live search, swipe actions and a
// navigation push to TSAppDetailViewController instead of the old action sheet.
@interface TSAppTableViewController : UITableViewController <UISearchResultsUpdating, UIDocumentPickerDelegate, LSApplicationWorkspaceObserverProtocol>

@end

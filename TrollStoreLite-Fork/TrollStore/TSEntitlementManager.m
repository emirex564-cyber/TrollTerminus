#import "TSEntitlementManager.h"
#import <TSUtil.h>

@interface TSEntitlementManagerController ()
{
	TSAppInfo* _appInfo;
	NSString* _appId;
	NSString* _executablePath;
	NSMutableDictionary* _customEntitlements;
	NSDictionary* _currentEntitlements;
	NSArray* _presets; // array of @[key, value]
}
@end

@implementation TSEntitlementManagerController

- (instancetype)initWithAppInfo:(TSAppInfo*)appInfo
{
	self = [super initWithStyle:UITableViewStyleInsetGrouped];
	if(self)
	{
		_appInfo = appInfo;
		_appId = [appInfo bundleIdentifier];
		NSString* bundlePath = [appInfo bundlePath];
		NSDictionary* info = [NSDictionary dictionaryWithContentsOfFile:[bundlePath stringByAppendingPathComponent:@"Info.plist"]];
		_executablePath = [bundlePath stringByAppendingPathComponent:info[@"CFBundleExecutable"]];
		[self reloadData];
	}
	return self;
}

- (void)reloadData
{
	NSDictionary* all = [NSDictionary dictionaryWithContentsOfFile:TS_CUSTOM_ENTS_PATH];
	NSDictionary* mine = ([all isKindOfClass:NSDictionary.class] && [all[_appId] isKindOfClass:NSDictionary.class]) ? all[_appId] : @{};
	_customEntitlements = [mine mutableCopy];

	_currentEntitlements = dumpEntitlementsFromBinaryAtPath(_executablePath) ?: @{};

	_presets = @[
		@[@"get-task-allow", @YES],
		@[@"task_for_pid-allow", @YES],
		@[@"com.apple.system-task-ports", @YES],
		@[@"platform-application", @YES],
		@[@"com.apple.security.no-sandbox", @YES],
		@[@"com.apple.private.security.no-container", @YES],
		@[@"com.apple.private.security.container-required", _appId ?: @"com.example.app"],
		@[@"com.apple.security.exception.files.absolute-path.read-write", @[@"/"]],
		@[@"com.apple.security.cs.allow-unsigned-executable-memory", @YES],
		@[@"com.apple.security.cs.disable-library-validation", @YES],
		@[@"com.apple.springboard.launchapplications", @YES],
		@[@"com.apple.private.cs.debugger", @YES],
		@[@"com.apple.private.tcc.allow", @[@"kTCCServicePhotos", @"kTCCServiceCamera"]],
		@[@"jb.pmap_cs.custom_trust", @"PMAP_CS_APP_STORE"],
	];
}

- (void)viewDidLoad
{
	[super viewDidLoad];
	self.title = @"Entitlement Manager";
	self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(donePressed)];
	self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
}

- (void)donePressed
{
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveCustomEntitlements
{
	NSDictionary* all = [NSDictionary dictionaryWithContentsOfFile:TS_CUSTOM_ENTS_PATH];
	NSMutableDictionary* m = [all isKindOfClass:NSDictionary.class] ? [all mutableCopy] : [NSMutableDictionary new];
	if(_customEntitlements.count) m[_appId] = _customEntitlements.copy;
	else [m removeObjectForKey:_appId];
	[m writeToFile:TS_CUSTOM_ENTS_PATH atomically:YES];
}

#pragma mark - Table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView
{
	return 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
	if(section == 0) return _customEntitlements.count + 1; // + add
	if(section == 1) return 1; // apply & resign
	return _currentEntitlements.count;
}

- (NSString*)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
	if(section == 0) return @"Custom Entitlements (merged on install)";
	if(section == 1) return @"Apply";
	return @"Current Entitlements (from binary)";
}

- (NSString*)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section
{
	if(section == 0) return @"Added keys override the entitlements inside the IPA when TrollStore Lite signs it. Tap a row to edit, swipe to delete.";
	if(section == 1) return @"Re-signs the installed app binary with the custom entitlements right now, then refreshes its LaunchServices registration. Respring afterwards.";
	return nil;
}

- (NSArray*)customKeys
{
	return [_customEntitlements.allKeys sortedArrayUsingSelector:@selector(compare:)];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
	UITableViewCell* cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
	if(indexPath.section == 0)
	{
		NSArray* keys = [self customKeys];
		if(indexPath.row < (NSInteger)keys.count)
		{
			NSString* key = keys[indexPath.row];
			id value = _customEntitlements[key];
			cell.textLabel.text = key;
			cell.textLabel.numberOfLines = 2;
			cell.textLabel.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
			cell.detailTextLabel.text = [value description];
			cell.detailTextLabel.numberOfLines = 1;
			cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
		}
		else
		{
			cell.textLabel.text = @"+ Add Entitlement…";
			cell.textLabel.textColor = self.view.tintColor;
		}
	}
	else if(indexPath.section == 1)
	{
		cell.textLabel.text = @"Apply & Re-sign Now";
		cell.textLabel.textColor = self.view.tintColor;
	}
	else
	{
		NSArray* keys = [_currentEntitlements.allKeys sortedArrayUsingSelector:@selector(compare:)];
		NSString* key = keys[indexPath.row];
		cell.textLabel.text = key;
		cell.textLabel.numberOfLines = 2;
		cell.textLabel.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
		cell.detailTextLabel.text = [_currentEntitlements[key] description];
		cell.detailTextLabel.numberOfLines = 1;
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
	}
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if(indexPath.section == 0)
	{
		NSArray* keys = [self customKeys];
		if(indexPath.row < (NSInteger)keys.count)
		{
			[self editEntitlementWithKey:keys[indexPath.row]];
		}
		else
		{
			[self addEntitlementPressed];
		}
	}
	else if(indexPath.section == 1)
	{
		[self applyAndResign];
	}
}

- (void)editEntitlementWithKey:(NSString*)key
{
	UIAlertController* alert = [UIAlertController alertControllerWithTitle:key message:@"Value (true / false / text / [a,b,c])" preferredStyle:UIAlertControllerStyleAlert];
	[alert addTextFieldWithConfigurationHandler:^(UITextField* tf) {
		tf.text = [_customEntitlements[key] description];
		tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
		tf.autocorrectionType = UITextAutocorrectionTypeNo;
	}];
	[alert addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
		_customEntitlements[key] = TSParseEntitlementValue(alert.textFields.firstObject.text);
		[self saveCustomEntitlements];
		[self.tableView reloadData];
	}]];
	[alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	[self presentViewController:alert animated:YES completion:nil];
}

static id TSParseEntitlementValue(NSString* text)
{
	if(!text) return @"";
	NSString* t = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if([t caseInsensitiveCompare:@"true"] == NSOrderedSame || [t isEqualToString:@"1"]) return @YES;
	if([t caseInsensitiveCompare:@"false"] == NSOrderedSame || [t isEqualToString:@"0"]) return @NO;
	if([t hasPrefix:@"["] && [t hasSuffix:@"]"])
	{
		NSString* inner = [t substringWithRange:NSMakeRange(1, t.length - 2)];
		NSMutableArray* arr = [NSMutableArray new];
		for(NSString* part in [inner componentsSeparatedByString:@","])
		{
			NSString* p = [part stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
			if(p.length) [arr addObject:p];
		}
		return arr.copy;
	}
	return t;
}

- (void)addEntitlementPressed
{
	UIAlertController* sheet = [UIAlertController alertControllerWithTitle:@"Add Entitlement" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
	for(NSArray* preset in _presets)
	{
		[sheet addAction:[UIAlertAction actionWithTitle:preset[0] style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
			_customEntitlements[preset[0]] = preset[1];
			[self saveCustomEntitlements];
			[self.tableView reloadData];
		}]];
	}
	[sheet addAction:[UIAlertAction actionWithTitle:@"Custom Key…" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
		[self customKeyPressed];
	}]];
	[sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	sheet.popoverPresentationController.sourceView = self.tableView;
	sheet.popoverPresentationController.sourceRect = self.tableView.bounds;
	[self presentViewController:sheet animated:YES completion:nil];
}

- (void)customKeyPressed
{
	UIAlertController* alert = [UIAlertController alertControllerWithTitle:@"Custom Entitlement" message:@"Key" preferredStyle:UIAlertControllerStyleAlert];
	[alert addTextFieldWithConfigurationHandler:^(UITextField* tf) {
		tf.placeholder = @"com.example.entitlement";
		tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
		tf.autocorrectionType = UITextAutocorrectionTypeNo;
	}];
	[alert addAction:[UIAlertAction actionWithTitle:@"Next" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
		NSString* key = alert.textFields.firstObject.text;
		if(!key.length) return;
		UIAlertController* val = [UIAlertController alertControllerWithTitle:key message:@"Value (true / false / text / [a,b,c])" preferredStyle:UIAlertControllerStyleAlert];
		[val addTextFieldWithConfigurationHandler:^(UITextField* tf) {
			tf.text = @"true";
			tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
			tf.autocorrectionType = UITextAutocorrectionTypeNo;
		}];
		[val addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a2) {
			_customEntitlements[key] = TSParseEntitlementValue(val.textFields.firstObject.text);
			[self saveCustomEntitlements];
			[self.tableView reloadData];
		}]];
		[val addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
		[self presentViewController:val animated:YES completion:nil];
	}]];
	[alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	[self presentViewController:alert animated:YES completion:nil];
}

- (void)applyAndResign
{
	NSString* appId = _appId;
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		[self saveCustomEntitlements];
		NSString* out = nil;
		int ret = spawnRoot(rootHelperPath(), @[@"resign", appId ?: @""], &out, nil);
		dispatch_async(dispatch_get_main_queue(), ^{
			if(ret == 0)
			{
				UIAlertController* ok = [UIAlertController alertControllerWithTitle:@"Re-signed" message:@"The app binary was re-signed with the custom entitlements and its registration was refreshed. Respring, then launch the app." preferredStyle:UIAlertControllerStyleAlert];
				[ok addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
					respring();
				}]];
				[ok addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
				[self presentViewController:ok animated:YES completion:nil];
			}
			else
			{
				UIAlertController* err = [UIAlertController alertControllerWithTitle:@"Re-sign Failed" message:[NSString stringWithFormat:@"trollstorehelper returned %d\n%@", ret, out ?: @""] preferredStyle:UIAlertControllerStyleAlert];
				[err addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
				[self presentViewController:err animated:YES completion:nil];
			}
		});
	});
}

@end

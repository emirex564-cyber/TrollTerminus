#import "TSAppDetailViewController.h"
#import "TSApplicationsManager.h"
#import "TSEntitlementManager.h"
#import "TSUtil.h"
#import <TSPresentationDelegate.h>

@interface TSAppInfo (TSDetailAdditions)
- (void)enumerateAllEntitlements:(void (^)(NSString* key, NSObject* value, BOOL* stop))enumerateBlock;
@end

typedef NS_ENUM(NSInteger, TSDetailSection) {
	TSDetailSectionHeader = 0,
	TSDetailSectionInfo,
	TSDetailSectionActions,
	TSDetailSectionEntitlements,
	TSDetailSectionCount
};

@interface TSAppDetailViewController ()
{
	TSAppInfo* _appInfo;
	BOOL _loadedFullInfo;
	NSArray<NSString*>* _entitlementKeys;
	NSDictionary* _entitlementPreview;
}
@end

@implementation TSAppDetailViewController

- (instancetype)initWithAppInfo:(TSAppInfo*)appInfo
{
	self = [super initWithStyle:UITableViewStyleInsetGrouped];
	if(self)
	{
		_appInfo = appInfo;
		_entitlementKeys = @[];
		_entitlementPreview = @{};
	}
	return self;
}

- (void)viewDidLoad
{
	[super viewDidLoad];
	self.title = [_appInfo displayName] ?: @"App";
	self.tableView.rowHeight = UITableViewAutomaticDimension;
	self.tableView.estimatedRowHeight = 52;
	self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];

	[_appInfo loadInfoWithCompletion:^(NSError* error) {
		dispatch_async(dispatch_get_main_queue(), ^{
			self->_loadedFullInfo = (error == nil);
			[self rebuildEntitlementPreview];
			[self.tableView reloadData];
		});
	}];
}

- (void)rebuildEntitlementPreview
{
	NSMutableDictionary* preview = [NSMutableDictionary new];
	NSMutableArray<NSString*>* keys = [NSMutableArray new];
	@try {
		[_appInfo enumerateAllEntitlements:^(NSString* key, NSObject* value, BOOL* stop) {
			if(!key) return;
			[keys addObject:key];
			if(keys.count <= 8) preview[key] = value ?: @"";
		}];
	} @catch(NSException* e) {
		NSLog(@"[TrollStoreLite] entitlement enumeration failed: %@", e);
	}
	[keys sortUsingSelector:@selector(compare:)];
	_entitlementKeys = keys.copy;
	_entitlementPreview = preview.copy;
}

#pragma mark - Helpers

- (NSString*)registrationDisplay
{
	NSString* state = [_appInfo registrationState];
	if(state.length == 0) return @"Unknown";
	return state;
}

- (BOOL)isUninstallableRegistration
{
	NSString* state = [_appInfo registrationState];
	return [state isEqualToString:@"System"] || [state isEqualToString:@"User"];
}

- (void)showAlertWithTitle:(NSString*)title message:(NSString*)message
{
	UIAlertController* alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
	[alert addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
	[self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - Table

- (NSInteger)numberOfSectionsInTableView:(UITableView*)tableView
{
	return TSDetailSectionCount;
}

- (NSInteger)tableView:(UITableView*)tableView numberOfRowsInSection:(NSInteger)section
{
	switch(section)
	{
		case TSDetailSectionHeader: return 1;
		case TSDetailSectionInfo: return 4;
		case TSDetailSectionActions: return 4 + ([_appInfo isDebuggable] ? 1 : 0);
		case TSDetailSectionEntitlements: return MIN(_entitlementKeys.count, 8) + 1;
	}
	return 0;
}

- (NSString*)tableView:(UITableView*)tableView titleForHeaderInSection:(NSInteger)section
{
	switch(section)
	{
		case TSDetailSectionInfo: return @"Information";
		case TSDetailSectionActions: return @"Actions";
		case TSDetailSectionEntitlements: return @"Entitlements";
	}
	return nil;
}

- (NSString*)tableView:(UITableView*)tableView titleForFooterInSection:(NSInteger)section
{
	if(section == TSDetailSectionEntitlements)
	{
		return [NSString stringWithFormat:@"%lu entitlement key%@ in the main binary. Use the Entitlement Manager to add, edit or re-sign.", (unsigned long)_entitlementKeys.count, _entitlementKeys.count == 1 ? @"" : @"s"];
	}
	return nil;
}

- (UITableViewCell*)basicCellWithTitle:(NSString*)title value:(NSString*)value
{
	UITableViewCell* cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
	cell.textLabel.text = title;
	cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
	cell.detailTextLabel.text = value;
	cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
	cell.detailTextLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	cell.detailTextLabel.numberOfLines = 0;
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	return cell;
}

- (UITableViewCell*)actionCellWithTitle:(NSString*)title symbol:(NSString*)symbol color:(UIColor*)color
{
	UITableViewCell* cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
	cell.textLabel.text = title;
	cell.textLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightMedium];
	cell.textLabel.textColor = color ?: self.view.tintColor;
	cell.imageView.image = [UIImage systemImageNamed:symbol];
	cell.imageView.tintColor = color ?: self.view.tintColor;
	cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
	return cell;
}

- (UITableViewCell*)headerCell
{
	static NSString* headerId = @"TSDetailHeaderCell";
	UITableViewCell* cell = [self.tableView dequeueReusableCellWithIdentifier:headerId];
	if(!cell)
	{
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:headerId];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;

		UIImageView* iconView = [[UIImageView alloc] initWithFrame:CGRectMake(16, 14, 62, 62)];
		iconView.contentMode = UIViewContentModeScaleAspectFit;
		iconView.layer.cornerRadius = 15.0;
		iconView.layer.cornerCurve = kCACornerCurveContinuous;
		iconView.layer.masksToBounds = YES;
		iconView.layer.borderWidth = 0.5;
		iconView.layer.borderColor = [UIColor separatorColor].CGColor;
		iconView.tag = 101;
		[cell.contentView addSubview:iconView];

		UILabel* name = [[UILabel alloc] initWithFrame:CGRectMake(90, 18, 200, 24)];
		name.font = [UIFont systemFontOfSize:19 weight:UIFontWeightBold];
		name.textColor = [UIColor labelColor];
		name.tag = 102;
		name.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[cell.contentView addSubview:name];

		UILabel* sub = [[UILabel alloc] initWithFrame:CGRectMake(90, 44, 200, 18)];
		sub.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightRegular];
		sub.textColor = [UIColor secondaryLabelColor];
		sub.tag = 103;
		sub.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[cell.contentView addSubview:sub];

		UILabel* ver = [[UILabel alloc] initWithFrame:CGRectMake(90, 64, 200, 16)];
		ver.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
		ver.textColor = [UIColor secondaryLabelColor];
		ver.tag = 104;
		ver.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[cell.contentView addSubview:ver];
	}
	UIImageView* iconView = [cell.contentView viewWithTag:101];
	UILabel* name = [cell.contentView viewWithTag:102];
	UILabel* sub = [cell.contentView viewWithTag:103];
	UILabel* ver = [cell.contentView viewWithTag:104];

	UIImage* icon = nil;
	@try { icon = [_appInfo iconForSize:CGSizeMake(29, 29)]; } @catch(NSException* e) { icon = nil; }
	iconView.image = icon ?: [UIImage systemImageNamed:@"square.stack.3d.up.fill"];
	name.text = [_appInfo displayName] ?: @"Unknown";
	sub.text = [_appInfo bundleIdentifier] ?: @"(no bundle id)";
	NSString* version = [_appInfo versionString];
	ver.text = version.length ? [NSString stringWithFormat:@"Version %@", version] : @"";
	return cell;
}

- (UITableViewCell*)tableView:(UITableView*)tableView cellForRowAtIndexPath:(NSIndexPath*)indexPath
{
	if(indexPath.section == TSDetailSectionHeader)
	{
		return [self headerCell];
	}
	if(indexPath.section == TSDetailSectionInfo)
	{
		switch(indexPath.row)
		{
			case 0: return [self basicCellWithTitle:@"Bundle ID" value:[_appInfo bundleIdentifier] ?: @"—"];
			case 1: return [self basicCellWithTitle:@"Version" value:[_appInfo versionString] ?: @"—"];
			case 2: return [self basicCellWithTitle:@"Size" value:_loadedFullInfo ? ([_appInfo sizeString] ?: @"—") : @"…"];
			case 3: return [self basicCellWithTitle:@"Registration" value:[self registrationDisplay]];
		}
	}
	if(indexPath.section == TSDetailSectionActions)
	{
		NSMutableArray<NSArray*>* actions = [NSMutableArray new];
		[actions addObject:@[@"Open", @"arrow.up.forward.app", (id)[UIColor systemGreenColor], @"open"]];
		if([_appInfo isDebuggable]) [actions addObject:@[@"Open with JIT", @"bolt.fill", (id)[UIColor systemOrangeColor], @"jit"]];
		[actions addObject:@[@"Entitlement Manager", @"key.fill", (id)[UIColor systemBlueColor], @"entitlements"]];
		[actions addObject:@[@"Change Registration", @"arrow.triangle.2.circlepath", (id)[UIColor systemTealColor], @"registration"]];
		[actions addObject:@[@"Uninstall App", @"trash", (id)[UIColor systemRedColor], @"uninstall"]];
		NSArray* item = actions[indexPath.row];
		return [self actionCellWithTitle:item[0] symbol:item[1] color:item[2]];
	}
	// Entitlements
	UITableViewCell* cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	if(indexPath.row < (NSInteger)MIN(_entitlementKeys.count, 8))
	{
		NSString* key = _entitlementKeys[indexPath.row];
		cell.textLabel.text = key;
		cell.textLabel.font = [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightRegular];
		cell.textLabel.numberOfLines = 2;
		cell.detailTextLabel.text = [_entitlementPreview[key] description];
		cell.detailTextLabel.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightRegular];
		cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
		cell.detailTextLabel.numberOfLines = 1;
	}
	else
	{
		cell = [self actionCellWithTitle:@"Open Entitlement Manager" symbol:@"key.fill" color:nil];
		cell.imageView.image = [UIImage systemImageNamed:@"key.fill"];
	}
	return cell;
}

- (void)tableView:(UITableView*)tableView didSelectRowAtIndexPath:(NSIndexPath*)indexPath
{
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if(indexPath.section == TSDetailSectionEntitlements)
	{
		if(indexPath.row >= (NSInteger)MIN(_entitlementKeys.count, 8))
		{
			[self openEntitlementManager];
		}
		return;
	}
	if(indexPath.section != TSDetailSectionActions) return;

	NSMutableArray<NSString*>* actionKeys = [NSMutableArray new];
	[actionKeys addObject:@"open"];
	if([_appInfo isDebuggable]) [actionKeys addObject:@"jit"];
	[actionKeys addObject:@"entitlements"];
	[actionKeys addObject:@"registration"];
	[actionKeys addObject:@"uninstall"];
	if(indexPath.row >= (NSInteger)actionKeys.count) return;
	NSString* action = actionKeys[indexPath.row];

	if([action isEqualToString:@"open"]) [self openAppWithJIT:NO];
	else if([action isEqualToString:@"jit"]) [self openAppWithJIT:YES];
	else if([action isEqualToString:@"entitlements"]) [self openEntitlementManager];
	else if([action isEqualToString:@"registration"]) [self switchRegistration];
	else if([action isEqualToString:@"uninstall"]) [self confirmUninstall];
}

#pragma mark - Actions

- (void)openAppWithJIT:(BOOL)jit
{
	TSApplicationsManager* appsManager = [TSApplicationsManager sharedInstance];
	NSString* appId = [_appInfo bundleIdentifier];
	BOOL didOpen = [appsManager openApplicationWithBundleID:appId];
	if(!didOpen)
	{
		NSString* message = @"";
		if([[self registrationDisplay] isEqualToString:@"User"])
		{
			message = @"This app has a \"User\" registration state, switch it to \"System\" and try again.";
		}
		[self showAlertWithTitle:[NSString stringWithFormat:@"Failed to open %@", appId ?: @"app"] message:message];
		return;
	}
	if(jit)
	{
		int ret = [appsManager enableJITForBundleID:appId];
		if(ret != 0)
		{
			[self showAlertWithTitle:@"Error" message:[NSString stringWithFormat:@"Enabling JIT failed: trollstorehelper returned %d", ret]];
		}
	}
}

- (void)openEntitlementManager
{
	TSEntitlementManagerController* entVC = [[TSEntitlementManagerController alloc] initWithAppInfo:_appInfo];
	UINavigationController* nav = [[UINavigationController alloc] initWithRootViewController:entVC];
	[self presentViewController:nav animated:YES completion:nil];
}

- (void)switchRegistration
{
	NSString* state = [self registrationDisplay];
	if(![state isEqualToString:@"System"] && ![state isEqualToString:@"User"])
	{
		[self showAlertWithTitle:@"Registration Unknown" message:@"This app is not registered with LaunchServices in a state that can be changed here."];
		return;
	}
	NSString* target = [state isEqualToString:@"System"] ? @"User" : @"System";
	UIAlertController* alert = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Switch to \"%@\" Registration", target]
		message:@"System apps are launchable without any setup. User apps show up in Settings and support file sharing, but stop launching until you switch them back to System."
		preferredStyle:UIAlertControllerStyleAlert];
	[alert addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"Switch to %@", target] style:[target isEqualToString:@"User"] ? UIAlertActionStyleDestructive : UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
		[[TSApplicationsManager sharedInstance] changeAppRegistration:[self->_appInfo bundlePath] toState:target];
		[self->_appInfo sync_loadBasicInfo];
		[self.tableView reloadData];
		if([target isEqualToString:@"System"])
		{
			[self showAlertWithTitle:@"Switched to System" message:@"Respring to finish: the app becomes launchable again after a respring."];
		}
	}]];
	[alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	[self presentViewController:alert animated:YES completion:nil];
}

- (void)confirmUninstall
{
	NSString* appName = [_appInfo displayName] ?: @"this app";
	UIAlertController* alert = [UIAlertController alertControllerWithTitle:@"Uninstall App?" message:[NSString stringWithFormat:@"Uninstalling '%@' will delete the app and its data.", appName] preferredStyle:UIAlertControllerStyleAlert];
	[alert addAction:[UIAlertAction actionWithTitle:@"Uninstall" style:UIAlertActionStyleDestructive handler:^(UIAlertAction* action) {
		TSApplicationsManager* appsManager = [TSApplicationsManager sharedInstance];
		NSString* appId = [self->_appInfo bundleIdentifier];
		if(appId) [appsManager uninstallApp:appId];
		else [appsManager uninstallAppByPath:[self->_appInfo bundlePath]];
		[self.navigationController popViewControllerAnimated:YES];
	}]];
	[alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	[self presentViewController:alert animated:YES completion:nil];
}

@end

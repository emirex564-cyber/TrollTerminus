#import "TSSettingsListController.h"
#import "TSUtil.h"
#import "TSPresentationDelegate.h"

extern NSUserDefaults* trollStoreUserDefaults(void);

typedef NS_ENUM(NSInteger, TSSettingsSection) {
	TSSettingsSectionMaintenance = 0,
	TSSettingsSectionInstallation,
	TSSettingsSectionURLScheme,
	TSSettingsSectionAbout,
	TSSettingsSectionCount
};

@interface TSSettingsHeaderView : UIView
@property (nonatomic, strong) UILabel* titleLabel;
@property (nonatomic, strong) UILabel* subtitleLabel;
@end

@implementation TSSettingsHeaderView
- (instancetype)initWithFrame:(CGRect)frame
{
	self = [super initWithFrame:frame];
	if(self)
	{
		self.titleLabel = [[UILabel alloc] init];
		self.titleLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightBold];
		self.titleLabel.textColor = [UIColor labelColor];
		self.titleLabel.text = @"TrollStore Lite";
		[self addSubview:self.titleLabel];

		self.subtitleLabel = [[UILabel alloc] init];
		self.subtitleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
		self.subtitleLabel.textColor = [UIColor secondaryLabelColor];
		[self addSubview:self.subtitleLabel];
	}
	return self;
}
- (void)layoutSubviews
{
	[super layoutSubviews];
	CGFloat inset = 20.0;
	CGFloat width = self.bounds.size.width - inset * 2;
	self.titleLabel.frame = CGRectMake(inset, 14, width, 32);
	self.subtitleLabel.frame = CGRectMake(inset, 48, width, 18);
}
@end

@interface TSSettingsListController ()
{
	UITableView* _tableView;
	TSSettingsHeaderView* _headerView;
}
@end

@implementation TSSettingsListController

- (instancetype)init
{
	return [super initWithStyle:UITableViewStyleInsetGrouped];
}

#pragma mark - Preferences

- (BOOL)urlSchemeEnabled
{
	return [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleURLTypes"] != nil;
}

- (NSInteger)installAlertConfiguration
{
	NSNumber* v = [trollStoreUserDefaults() objectForKey:@"installAlertConfiguration"];
	return v ? v.integerValue : 0;
}

- (void)setInstallAlertConfiguration:(NSInteger)value
{
	[trollStoreUserDefaults() setObject:@(value) forKey:@"installAlertConfiguration"];
}

- (NSInteger)installationMethod
{
	NSNumber* v = [trollStoreUserDefaults() objectForKey:@"installationMethod"];
	return v ? v.integerValue : 1;
}

- (void)setInstallationMethod:(NSInteger)value
{
	[trollStoreUserDefaults() setObject:@(value) forKey:@"installationMethod"];
}

- (NSInteger)uninstallationMethod
{
	NSNumber* v = [trollStoreUserDefaults() objectForKey:@"uninstallationMethod"];
	return v ? v.integerValue : 0;
}

- (void)setUninstallationMethod:(NSInteger)value
{
	[trollStoreUserDefaults() setObject:@(value) forKey:@"uninstallationMethod"];
}

- (NSArray<NSString*>*)installAlertNames
{
	return @[@"Always (Recommended)", @"Only on Remote URL Installs", @"Never (Not Recommended)"];
}

- (NSArray<NSString*>*)methodNames
{
	return @[@"installd", @"Custom"];
}

- (NSString*)trollStoreVersion
{
	NSString* shortVersion = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
	NSString* build = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleVersion"];
	if(shortVersion.length && build.length && ![shortVersion isEqualToString:build])
	{
		return [NSString stringWithFormat:@"%@ (%@)", shortVersion, build];
	}
	return shortVersion ?: build ?: @"2.1.2";
}

#pragma mark - View lifecycle

- (void)viewDidLoad
{
	[super viewDidLoad];
	self.title = @"Settings";
	self.tableView.rowHeight = UITableViewAutomaticDimension;
	self.tableView.estimatedRowHeight = 48.0;
	self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];

	_headerView = [[TSSettingsHeaderView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 76)];
	_headerView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	_headerView.subtitleLabel.text = [NSString stringWithFormat:@"Version %@  •  iOS 27 ready", [self trollStoreVersion]];
	self.tableView.tableHeaderView = _headerView;

	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadSettings) name:UIApplicationWillEnterForegroundNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadSettings) name:@"TrollStoreReloadSettingsNotification" object:nil];
}

- (void)viewWillAppear:(BOOL)animated
{
	[super viewWillAppear:animated];
	[self reloadSettings];
}

- (void)reloadSettings
{
	dispatch_async(dispatch_get_main_queue(), ^{
		[self.tableView reloadData];
	});
}

#pragma mark - Table

- (NSInteger)numberOfSectionsInTableView:(UITableView*)tableView
{
	return TSSettingsSectionCount;
}

- (NSInteger)tableView:(UITableView*)tableView numberOfRowsInSection:(NSInteger)section
{
	if(section == TSSettingsSectionMaintenance)
	{
		return trollStoreInactiveInstalledAppBundlePaths().count > 0 ? 4 : 3;
	}
	if(section == TSSettingsSectionInstallation) return 3;
	if(section == TSSettingsSectionURLScheme) return 1;
	if(section == TSSettingsSectionAbout) return 1;
	return 0;
}

- (NSString*)tableView:(UITableView*)tableView titleForHeaderInSection:(NSInteger)section
{
	switch(section)
	{
		case TSSettingsSectionMaintenance: return @"Maintenance";
		case TSSettingsSectionInstallation: return @"Installation";
		case TSSettingsSectionURLScheme: return @"URL Scheme";
		case TSSettingsSectionAbout: return @"About";
	}
	return nil;
}

- (NSString*)tableView:(UITableView*)tableView titleForFooterInSection:(NSInteger)section
{
	if(section == TSSettingsSectionMaintenance)
	{
		NSString* desc = @"";
		if(shouldRegisterAsUserByDefault())
		{
			desc = @"Apps will be registered as User by default since AppSync Unified is installed.\n\n";
		}
		else
		{
			desc = @"Apps will be registered as System by default since AppSync Unified is not installed. When apps lose their System registration and stop working, use Refresh App Registrations to fix them.\n\n";
		}
		return [desc stringByAppendingString:@"If an app does not appear right after installation, respring and it should appear."];
	}
	if(section == TSSettingsSectionInstallation)
	{
		return @"Installation Method: installd installs a placeholder through installd; Custom writes the bundle directly. Uninstallation Method: installd uses the system uninstaller; Custom deletes the bundle itself.";
	}
	if(section == TSSettingsSectionURLScheme)
	{
		return @"When enabled, apps and websites can trigger installs with apple-magnifier://install?url=<IPA_URL> and enable JIT with apple-magnifier://enable-jit?bundle-id=<BUNDLE_ID>.";
	}
	if(section == TSSettingsSectionAbout)
	{
		return @"TrollStore Lite is a fork of TrollStore (opa334) for jailbroken iOS, running on the TrollTerminus jailbreak.\n\nTrollStore is NOT for piracy!\n\nCredits:\nGoogle TAG, @alfiecg_dev: CoreTrust bug\n@lunotech11, @SerenaKit, @tylinux, @TheRealClarity, @dhinakg, @khanhduytran0: Various contributions\n@ProcursusTeam: uicache, ldid\n@cstar_ow: uicache\n@saurik: ldid";
	}
	return nil;
}

- (UITableViewCell*)basicCellWithTitle:(NSString*)title value:(NSString*)value accessory:(UITableViewCellAccessoryType)accessory
{
	UITableViewCell* cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
	cell.textLabel.text = title;
	cell.textLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightRegular];
	cell.detailTextLabel.text = value;
	cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
	cell.detailTextLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	cell.accessoryType = accessory;
	return cell;
}

- (UITableViewCell*)actionCellWithTitle:(NSString*)title symbol:(NSString*)symbol
{
	UITableViewCell* cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
	cell.textLabel.text = title;
	cell.textLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightMedium];
	cell.textLabel.textColor = self.view.tintColor;
	cell.imageView.image = [UIImage systemImageNamed:symbol];
	cell.imageView.tintColor = self.view.tintColor;
	return cell;
}

- (UITableViewCell*)tableView:(UITableView*)tableView cellForRowAtIndexPath:(NSIndexPath*)indexPath
{
	UITableViewCell* cell = nil;
	if(indexPath.section == TSSettingsSectionMaintenance)
	{
		if(indexPath.row == 0)
		{
			cell = [self actionCellWithTitle:@"Respring" symbol:@"arrow.clockwise.circle"];
		}
		else if(indexPath.row == 1)
		{
			cell = [self actionCellWithTitle:@"Refresh App Registrations" symbol:@"checklist"];
		}
		else if(indexPath.row == 2)
		{
			cell = [self actionCellWithTitle:@"Rebuild Icon Cache" symbol:@"paintbrush"];
		}
		else
		{
			NSUInteger count = trollStoreInactiveInstalledAppBundlePaths().count;
			NSString* title = [NSString stringWithFormat:@"Transfer %zu %@ %@", count, OTHER_APP_NAME, count > 1 ? @"Apps" : @"App"];
			cell = [self actionCellWithTitle:title symbol:@"arrow.left.arrow.right"];
		}
	}
	else if(indexPath.section == TSSettingsSectionInstallation)
	{
		if(indexPath.row == 0)
		{
			NSArray* names = [self installAlertNames];
			NSInteger idx = [self installAlertConfiguration];
			if(idx < 0 || idx >= (NSInteger)names.count) idx = 0;
			cell = [self basicCellWithTitle:@"Install Confirmation Alert" value:names[idx] accessory:UITableViewCellAccessoryDisclosureIndicator];
		}
		else if(indexPath.row == 1)
		{
			NSArray* names = [self methodNames];
			cell = [self basicCellWithTitle:@"Installation Method" value:names[[self installationMethod] == 0 ? 0 : 1] accessory:UITableViewCellAccessoryDisclosureIndicator];
		}
		else
		{
			NSArray* names = [self methodNames];
			cell = [self basicCellWithTitle:@"Uninstallation Method" value:names[[self uninstallationMethod] == 1 ? 1 : 0] accessory:UITableViewCellAccessoryDisclosureIndicator];
		}
	}
	else if(indexPath.section == TSSettingsSectionURLScheme)
	{
		cell = [self basicCellWithTitle:@"URL Scheme Enabled" value:nil accessory:UITableViewCellAccessoryNone];
		UISwitch* toggle = [[UISwitch alloc] init];
		toggle.on = [self urlSchemeEnabled];
		[toggle addTarget:self action:@selector(urlSchemeSwitchChanged:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
	}
	else
	{
		cell = [self basicCellWithTitle:@"TrollStore Lite" value:[self trollStoreVersion] accessory:UITableViewCellAccessoryNone];
	}
	return cell;
}

- (void)tableView:(UITableView*)tableView didSelectRowAtIndexPath:(NSIndexPath*)indexPath
{
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if(indexPath.section == TSSettingsSectionMaintenance)
	{
		if(indexPath.row == 0) respring();
		else if(indexPath.row == 1) [self refreshAppRegistrations];
		else if(indexPath.row == 2) [self rebuildIconCache];
		else [self transferApps];
	}
	else if(indexPath.section == TSSettingsSectionInstallation)
	{
		if(indexPath.row == 0) [self chooseInstallAlertConfiguration];
		else if(indexPath.row == 1) [self chooseMethodForRow:0];
		else [self chooseMethodForRow:1];
	}
}

#pragma mark - Actions

- (void)refreshAppRegistrations
{
	[TSPresentationDelegate startActivity:@"Refreshing"];
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		spawnRoot(rootHelperPath(), @[@"refresh"], nil, nil);
		respring();
		dispatch_async(dispatch_get_main_queue(), ^{
			[TSPresentationDelegate stopActivityWithCompletion:nil];
		});
	});
}

- (void)rebuildIconCache
{
	[TSPresentationDelegate startActivity:@"Rebuilding Icon Cache"];
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		spawnRoot(rootHelperPath(), @[@"refresh-all"], nil, nil);
		dispatch_async(dispatch_get_main_queue(), ^{
			[TSPresentationDelegate stopActivityWithCompletion:nil];
		});
	});
}

- (void)transferApps
{
	NSUInteger count = trollStoreInactiveInstalledAppBundlePaths().count;
	UIAlertController* confirm = [UIAlertController alertControllerWithTitle:@"Transfer Apps" message:[NSString stringWithFormat:@"This option will transfer %zu apps from %@ to %@. Continue?", count, OTHER_APP_NAME, APP_NAME] preferredStyle:UIAlertControllerStyleAlert];
	[confirm addAction:[UIAlertAction actionWithTitle:@"Transfer" style:UIAlertActionStyleDefault handler:^(UIAlertAction* action)
	{
		[TSPresentationDelegate startActivity:@"Transfering"];
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			NSString* log = nil;
			int ret = spawnRoot(rootHelperPath(), @[@"transfer-apps"], nil, &log);
			dispatch_async(dispatch_get_main_queue(), ^{
				[TSPresentationDelegate stopActivityWithCompletion:^
				{
					[self reloadSettings];
					if(ret != 0)
					{
						UIAlertController* err = [UIAlertController alertControllerWithTitle:@"Transfer Failed" message:[NSString stringWithFormat:@"trollstorehelper returned %d", ret] preferredStyle:UIAlertControllerStyleAlert];
						[err addAction:[UIAlertAction actionWithTitle:@"Copy Debug Log" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a)
						{
							[UIPasteboard generalPasteboard].string = log ?: @"";
						}]];
						[err addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
						[TSPresentationDelegate presentViewController:err animated:YES completion:nil];
					}
				}];
			});
		});
	}]];
	[confirm addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	[TSPresentationDelegate presentViewController:confirm animated:YES completion:nil];
}

- (void)urlSchemeSwitchChanged:(UISwitch*)toggle
{
	spawnRoot(rootHelperPath(), @[@"url-scheme", toggle.isOn ? @"enable" : @"disable"], nil, nil);
	UIAlertController* notice = [UIAlertController alertControllerWithTitle:@"URL Scheme Changed" message:@"In order to properly apply the URL scheme setting, rebuilding the icon cache is needed." preferredStyle:UIAlertControllerStyleAlert];
	[notice addAction:[UIAlertAction actionWithTitle:@"Rebuild Now" style:UIAlertActionStyleDefault handler:^(UIAlertAction* action)
	{
		[self rebuildIconCache];
	}]];
	[notice addAction:[UIAlertAction actionWithTitle:@"Rebuild Later" style:UIAlertActionStyleCancel handler:nil]];
	[TSPresentationDelegate presentViewController:notice animated:YES completion:nil];
}

- (void)chooseInstallAlertConfiguration
{
	NSArray* names = [self installAlertNames];
	UIAlertController* sheet = [UIAlertController alertControllerWithTitle:@"Install Confirmation Alert" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
	NSInteger current = [self installAlertConfiguration];
	for(NSUInteger i = 0; i < names.count; i++)
	{
		[sheet addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%@%@", names[i], ((NSInteger)i == current) ? @"  ✓" : @""] style:UIAlertActionStyleDefault handler:^(UIAlertAction* action)
		{
			[self setInstallAlertConfiguration:(NSInteger)i];
			[self reloadSettings];
		}]];
	}
	[sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	sheet.popoverPresentationController.sourceView = self.tableView;
	sheet.popoverPresentationController.sourceRect = self.tableView.bounds;
	[self presentViewController:sheet animated:YES completion:nil];
}

- (void)chooseMethodForRow:(NSInteger)row
{
	NSArray* names = [self methodNames];
	BOOL isInstall = (row == 0);
	NSInteger current = isInstall ? [self installationMethod] : [self uninstallationMethod];
	NSString* title = isInstall ? @"Installation Method" : @"Uninstallation Method";
	UIAlertController* sheet = [UIAlertController alertControllerWithTitle:title message:nil preferredStyle:UIAlertControllerStyleActionSheet];
	for(NSUInteger i = 0; i < names.count; i++)
	{
		[sheet addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%@%@", names[i], ((NSInteger)i == current) ? @"  ✓" : @""] style:UIAlertActionStyleDefault handler:^(UIAlertAction* action)
		{
			if(isInstall) [self setInstallationMethod:(NSInteger)i];
			else [self setUninstallationMethod:(NSInteger)i];
			[self reloadSettings];
		}]];
	}
	[sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	sheet.popoverPresentationController.sourceView = self.tableView;
	sheet.popoverPresentationController.sourceRect = self.tableView.bounds;
	[self presentViewController:sheet animated:YES completion:nil];
}

@end

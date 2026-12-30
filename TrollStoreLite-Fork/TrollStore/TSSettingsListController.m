#import "TSSettingsListController.h"
#import "TSUtil.h"
#import "TSPresentationDelegate.h"

extern NSUserDefaults* trollStoreUserDefaults(void);

typedef NS_ENUM(NSInteger, TSSettingsSection) {
	TSSettingsSectionUtilities = 0,
	TSSettingsSectionSecurity,
	TSSettingsSectionAdvanced,
	TSSettingsSectionAbout,
	TSSettingsSectionCount
};

@implementation TSSettingsListController
{
	UITableView* _tableView;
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

#pragma mark - View lifecycle

- (void)loadView
{
	_tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
	_tableView.dataSource = self;
	_tableView.delegate = self;
	_tableView.rowHeight = UITableViewAutomaticDimension;
	_tableView.estimatedRowHeight = 48.0;
	self.view = _tableView;
}

- (void)viewDidLoad
{
	[super viewDidLoad];
	self.title = @"Settings";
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
	dispatch_async(dispatch_get_main_queue(), ^
	{
		[_tableView reloadData];
	});
}

#pragma mark - Table view data source

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView
{
	return TSSettingsSectionCount;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
	if(section == TSSettingsSectionUtilities)
	{
		return trollStoreInactiveInstalledAppBundlePaths().count > 0 ? 4 : 3;
	}
	if(section == TSSettingsSectionSecurity) return 2;
	if(section == TSSettingsSectionAdvanced) return 2;
	if(section == TSSettingsSectionAbout) return 1;
	return 0;
}

- (NSString*)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
	switch(section)
	{
		case TSSettingsSectionUtilities: return @"Utilities";
		case TSSettingsSectionSecurity: return @"Security";
		case TSSettingsSectionAdvanced: return @"Advanced";
		default: return nil;
	}
}

- (NSString*)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section
{
	if(section == TSSettingsSectionUtilities)
	{
		NSString* desc = @"";
		if (shouldRegisterAsUserByDefault()) {
			desc = @"Apps will be registered as User by default since AppSync Unified is installed.\n\n";
		} else {
			desc = @"Apps will be registered as System by default since AppSync Unified is not installed. When apps lose their System registration and stop working, press \"Refresh App Registrations\" here to fix them.\n\n";
		}
		return [desc stringByAppendingString:@"If an app does not immediately appear after installation, respring here and it should appear afterwards."];
	}
	if(section == TSSettingsSectionSecurity)
	{
		return @"The URL Scheme, when enabled, will allow apps and websites to trigger TrollStore installations through the apple-magnifier://install?url=<IPA_URL> URL scheme and enable JIT through the apple-magnifier://enable-jit?bundle-id=<BUNDLE_ID> URL scheme.";
	}
	if(section == TSSettingsSectionAbout)
	{
		return [NSString stringWithFormat:@"%@ %@\n\n© 2022-2026 Lars Fröder (opa334)\n\nTrollStore is NOT for piracy!\n\nCredits:\nGoogle TAG, @alfiecg_dev: CoreTrust bug\n@lunotech11, @SerenaKit, @tylinux, @TheRealClarity, @dhinakg, @khanhduytran0: Various contributions\n@ProcursusTeam: uicache, ldid\n@cstar_ow: uicache\n@saurik: ldid", APP_NAME, [self trollStoreVersion]];
	}
	return nil;
}

- (NSString*)trollStoreVersion
{
	return [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleVersion"] ?: @"2.1.1";
}

- (UITableViewCell*)basicCellWithTitle:(NSString*)title value:(NSString*)value accessory:(UITableViewCellAccessoryType)accessory
{
	UITableViewCell* cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
	cell.textLabel.text = title;
	cell.detailTextLabel.text = value;
	cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
	cell.accessoryType = accessory;
	return cell;
}

- (UITableViewCell*)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
	UITableViewCell* cell = nil;
	if(indexPath.section == TSSettingsSectionUtilities)
	{
		NSArray* titles = @[@"Respring", @"Refresh App Registrations", @"Rebuild Icon Cache"];
		if(indexPath.row < titles.count)
		{
			cell = [self basicCellWithTitle:titles[indexPath.row] value:nil accessory:UITableViewCellAccessoryNone];
		}
		else
		{
			NSUInteger count = trollStoreInactiveInstalledAppBundlePaths().count;
			NSString* title = [NSString stringWithFormat:@"Transfer %zu %@ %@", count, OTHER_APP_NAME, count > 1 ? @"Apps" : @"App"];
			cell = [self basicCellWithTitle:title value:nil accessory:UITableViewCellAccessoryNone];
		}
	}
	else if(indexPath.section == TSSettingsSectionSecurity)
	{
		if(indexPath.row == 0)
		{
			cell = [self basicCellWithTitle:@"URL Scheme Enabled" value:nil accessory:UITableViewCellAccessoryNone];
			UISwitch* toggle = [[UISwitch alloc] init];
			toggle.on = [self urlSchemeEnabled];
			[toggle addTarget:self action:@selector(urlSchemeSwitchChanged:) forControlEvents:UIControlEventValueChanged];
			cell.accessoryView = toggle;
		}
		else
		{
			NSArray* names = [self installAlertNames];
			NSInteger idx = [self installAlertConfiguration];
			if(idx < 0 || idx >= (NSInteger)names.count) idx = 0;
			cell = [self basicCellWithTitle:@"Show Install Confirmation Alert" value:names[idx] accessory:UITableViewCellAccessoryDisclosureIndicator];
		}
	}
	else if(indexPath.section == TSSettingsSectionAdvanced)
	{
		NSArray* names = [self methodNames];
		if(indexPath.row == 0)
		{
			cell = [self basicCellWithTitle:@"Installation Method" value:names[[self installationMethod] == 0 ? 0 : 1] accessory:UITableViewCellAccessoryDisclosureIndicator];
		}
		else
		{
			cell = [self basicCellWithTitle:@"Uninstallation Method" value:names[[self uninstallationMethod] == 1 ? 1 : 0] accessory:UITableViewCellAccessoryDisclosureIndicator];
		}
	}
	else
	{
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
		cell.textLabel.text = @"TrollStore Lite";
		cell.textLabel.textColor = [UIColor secondaryLabelColor];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		cell.textLabel.numberOfLines = 2;
		cell.textLabel.font = [UIFont systemFontOfSize:13.0];
		cell.textLabel.text = [NSString stringWithFormat:@"TrollStore Lite %@", [self trollStoreVersion]];
	}
	return cell;
}

#pragma mark - Table view delegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if(indexPath.section == TSSettingsSectionUtilities)
	{
		if(indexPath.row == 0)
		{
			respring();
		}
		else if(indexPath.row == 1)
		{
			[self refreshAppRegistrations];
		}
		else if(indexPath.row == 2)
		{
			[self rebuildIconCache];
		}
		else
		{
			[self transferApps];
		}
	}
	else if(indexPath.section == TSSettingsSectionSecurity && indexPath.row == 1)
	{
		[self chooseInstallAlertConfiguration];
	}
	else if(indexPath.section == TSSettingsSectionAdvanced)
	{
		[self chooseMethodForRow:indexPath.row];
	}
}

#pragma mark - Actions

- (void)refreshAppRegistrations
{
	[TSPresentationDelegate startActivity:@"Refreshing"];
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^
	{
		spawnRoot(rootHelperPath(), @[@"refresh"], nil, nil);
		respring();
		dispatch_async(dispatch_get_main_queue(), ^
		{
			[TSPresentationDelegate stopActivityWithCompletion:nil];
		});
	});
}

- (void)rebuildIconCache
{
	[TSPresentationDelegate startActivity:@"Rebuilding Icon Cache"];
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^
	{
		spawnRoot(rootHelperPath(), @[@"refresh-all"], nil, nil);
		dispatch_async(dispatch_get_main_queue(), ^
		{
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
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^
		{
			NSString* log = nil;
			int ret = spawnRoot(rootHelperPath(), @[@"transfer-apps"], nil, &log);
			dispatch_async(dispatch_get_main_queue(), ^
			{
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
	UIAlertController* notice = [UIAlertController alertControllerWithTitle:@"URL Scheme Changed" message:@"In order to properly apply the change of the URL scheme setting, rebuilding the icon cache is needed." preferredStyle:UIAlertControllerStyleAlert];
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
	UIAlertController* sheet = [UIAlertController alertControllerWithTitle:@"Show Install Confirmation Alert" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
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
	sheet.popoverPresentationController.sourceView = _tableView;
	sheet.popoverPresentationController.sourceRect = _tableView.bounds;
	[TSPresentationDelegate presentViewController:sheet animated:YES completion:nil];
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
	sheet.popoverPresentationController.sourceView = _tableView;
	sheet.popoverPresentationController.sourceRect = _tableView.bounds;
	[TSPresentationDelegate presentViewController:sheet animated:YES completion:nil];
}

@end

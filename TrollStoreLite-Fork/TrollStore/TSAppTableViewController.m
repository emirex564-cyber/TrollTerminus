#import "TSAppTableViewController.h"
#import "TSApplicationsManager.h"
#import "TSInstallationController.h"
#import "TSAppDetailViewController.h"
#import "TSEntitlementManager.h"
#import "TSUtil.h"
#import <TSPresentationDelegate.h>
#import <objc/message.h>
@import UniformTypeIdentifiers;

#define TS_ICON_FORMAT_IPHONE 10
#define TS_ICON_FORMAT_IPAD 8

#pragma mark - Icon helpers

UIImage* imageWithSize(UIImage* image, CGSize size)
{
	if(!image) return nil;
	if(CGSizeEqualToSize(image.size, size)) return image;
	if(size.width <= 0 || size.height <= 0) size = CGSizeMake(58.0, 58.0);
	UIGraphicsBeginImageContextWithOptions(size, NO, UIScreen.mainScreen.scale);
	[image drawInRect:CGRectMake(0, 0, size.width, size.height)];
	UIImage* outImage = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return outImage;
}

static UIImage* TSSystemIconForBundleId(NSString* bundleId)
{
	if(!bundleId) return nil;
	SEL iconSel = NSSelectorFromString(@"_applicationIconImageForBundleIdentifier:format:scale:");
	if(![[UIImage class] respondsToSelector:iconSel]) return nil;
	NSInteger format = UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad ? TS_ICON_FORMAT_IPAD : TS_ICON_FORMAT_IPHONE;
	@try {
		typedef UIImage* (*IconFn)(Class, SEL, NSString*, NSInteger, double);
		return ((IconFn)objc_msgSend)([UIImage class], iconSel, bundleId, format, (double)[UIScreen mainScreen].scale);
	} @catch(NSException* e) {
		return nil;
	}
}

static UIImage* TSPlaceholderIcon(void)
{
	static UIImage* placeholder = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		placeholder = [UIImage systemImageNamed:@"square.stack.3d.up.fill"];
	});
	return placeholder;
}

#pragma mark - App cell

@interface TSAppTableViewCell : UITableViewCell
@property (nonatomic, strong) UIImageView* appIconView;
@property (nonatomic, strong) UILabel* nameLabel;
@property (nonatomic, strong) UILabel* idLabel;
@property (nonatomic, strong) UILabel* versionLabel;
@property (nonatomic, strong) UILabel* stateLabel;
@end

@implementation TSAppTableViewCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString*)reuseIdentifier
{
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if(self)
	{
		self.accessoryType = UITableViewCellAccessoryDisclosureIndicator;

		self.appIconView = [[UIImageView alloc] init];
		self.appIconView.translatesAutoresizingMaskIntoConstraints = NO;
		self.appIconView.contentMode = UIViewContentModeScaleAspectFit;
		self.appIconView.layer.cornerRadius = 13.0;
		self.appIconView.layer.cornerCurve = kCACornerCurveContinuous;
		self.appIconView.layer.masksToBounds = YES;
		self.appIconView.layer.borderWidth = 0.5;
		self.appIconView.layer.borderColor = [UIColor separatorColor].CGColor;
		[self.contentView addSubview:self.appIconView];

		self.nameLabel = [[UILabel alloc] init];
		self.nameLabel.translatesAutoresizingMaskIntoConstraints = NO;
		self.nameLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
		self.nameLabel.textColor = [UIColor labelColor];
		self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self.contentView addSubview:self.nameLabel];

		self.idLabel = [[UILabel alloc] init];
		self.idLabel.translatesAutoresizingMaskIntoConstraints = NO;
		self.idLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightRegular];
		self.idLabel.textColor = [UIColor secondaryLabelColor];
		self.idLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
		[self.contentView addSubview:self.idLabel];

		self.versionLabel = [[UILabel alloc] init];
		self.versionLabel.translatesAutoresizingMaskIntoConstraints = NO;
		self.versionLabel.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
		self.versionLabel.textColor = [UIColor secondaryLabelColor];
		self.versionLabel.textAlignment = NSTextAlignmentRight;
		self.versionLabel.text = @"";
		[self.contentView addSubview:self.versionLabel];

		self.stateLabel = [[UILabel alloc] init];
		self.stateLabel.translatesAutoresizingMaskIntoConstraints = NO;
		self.stateLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold];
		self.stateLabel.textAlignment = NSTextAlignmentCenter;
		self.stateLabel.layer.cornerRadius = 6.0;
		self.stateLabel.layer.cornerCurve = kCACornerCurveContinuous;
		self.stateLabel.layer.masksToBounds = YES;
		self.stateLabel.text = @"";
		[self.contentView addSubview:self.stateLabel];

		[NSLayoutConstraint activateConstraints:@[
			[self.appIconView.leadingAnchor constraintEqualToAnchor:self.contentView.layoutMarginsGuide.leadingAnchor],
			[self.appIconView.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
			[self.appIconView.widthAnchor constraintEqualToConstant:52],
			[self.appIconView.heightAnchor constraintEqualToConstant:52],

			[self.nameLabel.leadingAnchor constraintEqualToAnchor:self.appIconView.trailingAnchor constant:12],
			[self.nameLabel.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:11],
			[self.nameLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.versionLabel.leadingAnchor constant:-6],

			[self.versionLabel.trailingAnchor constraintEqualToAnchor:self.contentView.layoutMarginsGuide.trailingAnchor],
			[self.versionLabel.centerYAnchor constraintEqualToAnchor:self.nameLabel.centerYAnchor],
			[self.versionLabel.widthAnchor constraintGreaterThanOrEqualToConstant:34],

			[self.idLabel.leadingAnchor constraintEqualToAnchor:self.nameLabel.leadingAnchor],
			[self.idLabel.topAnchor constraintEqualToAnchor:self.nameLabel.bottomAnchor constant:2],
			[self.idLabel.trailingAnchor constraintEqualToAnchor:self.stateLabel.leadingAnchor constant:-6],

			[self.stateLabel.trailingAnchor constraintEqualToAnchor:self.contentView.layoutMarginsGuide.trailingAnchor],
			[self.stateLabel.centerYAnchor constraintEqualToAnchor:self.idLabel.centerYAnchor],
			[self.stateLabel.widthAnchor constraintGreaterThanOrEqualToConstant:54],
			[self.stateLabel.heightAnchor constraintEqualToConstant:18]
		]];
	}
	return self;
}

- (void)configureWithAppInfo:(TSAppInfo*)appInfo icon:(UIImage*)icon
{
	self.nameLabel.text = [appInfo displayName] ?: @"Unknown";
	self.idLabel.text = [appInfo bundleIdentifier] ?: @"(no bundle id)";
	NSString* version = [appInfo versionString];
	self.versionLabel.text = version.length ? [NSString stringWithFormat:@"v%@", version] : @"";
	self.appIconView.image = icon ?: TSPlaceholderIcon();

	NSString* state = [appInfo registrationState];
	if([state isEqualToString:@"System"])
	{
		self.stateLabel.text = @" SYSTEM ";
		self.stateLabel.textColor = [UIColor systemGreenColor];
		self.stateLabel.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.15];
	}
	else if([state isEqualToString:@"User"])
	{
		self.stateLabel.text = @" USER ";
		self.stateLabel.textColor = [UIColor systemOrangeColor];
		self.stateLabel.backgroundColor = [[UIColor systemOrangeColor] colorWithAlphaComponent:0.15];
	}
	else
	{
		self.stateLabel.text = @"  ";
		self.stateLabel.backgroundColor = [UIColor clearColor];
	}
}

@end

#pragma mark - Header view

@interface TSAppsHeaderView : UIView
@property (nonatomic, strong) UILabel* titleLabel;
@property (nonatomic, strong) UILabel* subtitleLabel;
@end

@implementation TSAppsHeaderView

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
		self.subtitleLabel.text = @"iOS 27 ready";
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

#pragma mark - Apps controller

@interface TSAppTableViewController ()
{
	NSArray<TSAppInfo*>* _cachedAppInfos;
	NSMutableDictionary<NSString*, UIImage*>* _cachedIcons;
	UISearchController* _searchController;
	NSString* _searchKey;
	TSAppsHeaderView* _headerView;
}
@end

@implementation TSAppTableViewController

- (instancetype)init
{
	return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad
{
	[super viewDidLoad];

	self.title = @"Apps";
	self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
	self.tableView.separatorInset = UIEdgeInsetsMake(0, 78, 0, 0);
	self.tableView.rowHeight = 76.0;
	self.tableView.allowsMultipleSelectionDuringEditing = NO;
	self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];

	_cachedAppInfos = @[];
	_cachedIcons = [NSMutableDictionary new];

	[self setUpHeader];
	[self setUpNavigationBar];
	[self setUpSearchBar];

	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadAppsAsync) name:@"ApplicationsChanged" object:nil];
	[[LSApplicationWorkspace defaultWorkspace] addObserver:self];

	[self reloadAppsAsync];
}

- (void)dealloc
{
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	[[LSApplicationWorkspace defaultWorkspace] removeObserver:self];
}

- (void)setUpHeader
{
	_headerView = [[TSAppsHeaderView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 76)];
	_headerView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.tableView.tableHeaderView = _headerView;
}

- (void)updateHeader
{
	_headerView.subtitleLabel.text = [NSString stringWithFormat:@"%lu app%@ installed  •  iOS 27 ready",
		(unsigned long)_cachedAppInfos.count, _cachedAppInfos.count == 1 ? @"" : @"s"];
}

- (void)setUpNavigationBar
{
	UIAction* installFromFileAction = [UIAction actionWithTitle:@"Install IPA File" image:[UIImage systemImageNamed:@"doc.badge.plus"] identifier:@"InstallIPAFile" handler:^(__kindof UIAction* action)
	{
		[self presentDocumentPicker];
	}];

	UIAction* installFromURLAction = [UIAction actionWithTitle:@"Install from URL" image:[UIImage systemImageNamed:@"link.badge.plus"] identifier:@"InstallFromURL" handler:^(__kindof UIAction* action)
	{
		[self presentInstallFromURLAlert];
	}];

	UIMenu* installMenu = [UIMenu menuWithTitle:@"Install" children:@[installFromFileAction, installFromURLAction]];
	self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"plus"] menu:installMenu];
}

- (void)setUpSearchBar
{
	_searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
	_searchController.searchResultsUpdater = self;
	_searchController.obscuresBackgroundDuringPresentation = NO;
	self.navigationItem.searchController = _searchController;
	self.navigationItem.hidesSearchBarWhenScrolling = YES;
}

- (void)presentDocumentPicker
{
	UTType* ipaType = [UTType typeWithFilenameExtension:@"ipa" conformingToType:UTTypeData];
	UTType* tipaType = [UTType typeWithFilenameExtension:@"tipa" conformingToType:UTTypeData];
	UIDocumentPickerViewController* picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[ipaType, tipaType]];
	picker.allowsMultipleSelection = NO;
	picker.delegate = self;
	[TSPresentationDelegate presentViewController:picker animated:YES completion:nil];
}

- (void)presentInstallFromURLAlert
{
	UIAlertController* alert = [UIAlertController alertControllerWithTitle:@"Install from URL" message:@"Paste the direct link to an .ipa file" preferredStyle:UIAlertControllerStyleAlert];
	[alert addTextFieldWithConfigurationHandler:^(UITextField* textField) {
		textField.placeholder = @"https://example.com/App.ipa";
		textField.keyboardType = UIKeyboardTypeURL;
		textField.autocapitalizationType = UITextAutocapitalizationTypeNone;
		textField.autocorrectionType = UITextAutocorrectionTypeNo;
	}];
	[alert addAction:[UIAlertAction actionWithTitle:@"Install" style:UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
		NSString* urlString = alert.textFields.firstObject.text;
		NSURL* remoteURL = [NSURL URLWithString:urlString];
		if(remoteURL)
		{
			[TSInstallationController handleAppInstallFromRemoteURL:remoteURL completion:nil];
		}
	}]];
	[alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	[self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - Loading

- (NSArray<TSAppInfo*>*)loadAppInfos
{
	NSArray* appPaths = [[TSApplicationsManager sharedInstance] installedAppPaths] ?: @[];
	NSMutableArray<TSAppInfo*>* appInfos = [NSMutableArray new];
	for(NSString* appPath in appPaths)
	{
		@try {
			TSAppInfo* appInfo = [[TSAppInfo alloc] initWithAppBundlePath:appPath];
			[appInfo sync_loadBasicInfo];
			if(appInfo) [appInfos addObject:appInfo];
		} @catch(NSException* e) {
			NSLog(@"[TrollStoreLite] skipping %@: %@", appPath, e);
		}
	}
	[appInfos sortUsingComparator:^(TSAppInfo* a, TSAppInfo* b) {
		return [[a displayName] localizedStandardCompare:[b displayName]];
	}];
	return appInfos.copy;
}

- (void)reloadAppsAsync
{
	dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
		NSArray<TSAppInfo*>* infos = [self loadAppInfos];
		dispatch_async(dispatch_get_main_queue(), ^{
			self->_cachedAppInfos = infos;
			[self updateHeader];
			[self.tableView reloadData];
		});
	});
}

- (NSArray<TSAppInfo*>*)filteredAppInfos
{
	if(_searchKey.length == 0) return _cachedAppInfos;
	NSMutableArray<TSAppInfo*>* out = [NSMutableArray new];
	for(TSAppInfo* info in _cachedAppInfos)
	{
		NSString* name = [info displayName] ?: @"";
		NSString* bid = [info bundleIdentifier] ?: @"";
		if([name localizedCaseInsensitiveContainsString:_searchKey] || [bid localizedCaseInsensitiveContainsString:_searchKey])
		{
			[out addObject:info];
		}
	}
	return out;
}

- (UIImage*)iconForAppInfo:(TSAppInfo*)appInfo
{
	NSString* appId = [appInfo bundleIdentifier];
	if(appId)
	{
		UIImage* cached = _cachedIcons[appId];
		if(cached) return cached;
		UIImage* icon = imageWithSize(TSSystemIconForBundleId(appId), CGSizeMake(58, 58));
		if(!icon)
		{
			@try { icon = imageWithSize([appInfo iconForSize:CGSizeMake(29, 29)], CGSizeMake(58, 58)); } @catch(NSException* e) { icon = nil; }
		}
		if(icon && appId) _cachedIcons[appId] = icon;
		return icon;
	}
	return nil;
}

#pragma mark - Table data

- (NSInteger)numberOfSectionsInTableView:(UITableView*)tableView
{
	return 1;
}

- (NSInteger)tableView:(UITableView*)tableView numberOfRowsInSection:(NSInteger)section
{
	return [self filteredAppInfos].count;
}

- (NSString*)tableView:(UITableView*)tableView titleForFooterInSection:(NSInteger)section
{
	if(_cachedAppInfos.count == 0)
	{
		return @"No apps installed through TrollStore Lite yet. Tap + to install an unsigned .ipa, or open one from Files and share it with TrollStore Lite.";
	}
	return @"Tap an app for details, actions and the Entitlement Manager. Swipe left to uninstall.";
}

- (UITableViewCell*)tableView:(UITableView*)tableView cellForRowAtIndexPath:(NSIndexPath*)indexPath
{
	TSAppTableViewCell* cell = (TSAppTableViewCell*)[tableView dequeueReusableCellWithIdentifier:@"TSAppCell"];
	if(!cell)
	{
		cell = [[TSAppTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"TSAppCell"];
	}
	NSArray<TSAppInfo*>* list = [self filteredAppInfos];
	if(indexPath.row < (NSInteger)list.count)
	{
		TSAppInfo* info = list[indexPath.row];
		[cell configureWithAppInfo:info icon:[self iconForAppInfo:info]];
	}
	return cell;
}

#pragma mark - Selection

- (void)tableView:(UITableView*)tableView didSelectRowAtIndexPath:(NSIndexPath*)indexPath
{
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	NSArray<TSAppInfo*>* list = [self filteredAppInfos];
	if(indexPath.row >= (NSInteger)list.count) return;
	TSAppInfo* info = list[indexPath.row];
	TSAppDetailViewController* detail = [[TSAppDetailViewController alloc] initWithAppInfo:info];
	[self.navigationController pushViewController:detail animated:YES];
}

- (UIContextMenuConfiguration*)tableView:(UITableView*)tableView contextMenuConfigurationForRowAtIndexPath:(NSIndexPath*)indexPath point:(CGPoint)point
{
	NSArray<TSAppInfo*>* list = [self filteredAppInfos];
	if(indexPath.row >= (NSInteger)list.count) return nil;
	TSAppInfo* info = list[indexPath.row];

	return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu* _Nullable(NSArray<UIMenuElement*>* _Nonnull suggestedActions)
	{
		NSMutableArray<UIMenuElement*>* actions = [NSMutableArray new];
		[actions addObject:[UIAction actionWithTitle:@"Open" image:[UIImage systemImageNamed:@"arrow.up.forward.app"] identifier:nil handler:^(__kindof UIAction* a) {
			[self openApp:info enableJIT:NO];
		}]];
		if([info isDebuggable])
		{
			[actions addObject:[UIAction actionWithTitle:@"Open with JIT" image:[UIImage systemImageNamed:@"bolt.fill"] identifier:nil handler:^(__kindof UIAction* a) {
				[self openApp:info enableJIT:YES];
			}]];
		}
		[actions addObject:[UIAction actionWithTitle:@"Entitlement Manager" image:[UIImage systemImageNamed:@"key.fill"] identifier:nil handler:^(__kindof UIAction* a) {
			[self showEntitlementManagerForAppInfo:info];
		}]];
		[actions addObject:[UIAction actionWithTitle:@"Details" image:[UIImage systemImageNamed:@"info.circle"] identifier:nil handler:^(__kindof UIAction* a) {
			TSAppDetailViewController* detail = [[TSAppDetailViewController alloc] initWithAppInfo:info];
			[self.navigationController pushViewController:detail animated:YES];
		}]];
		UIMenu* destructive = [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:@[
			[UIAction actionWithTitle:@"Uninstall" image:[UIImage systemImageNamed:@"trash"] identifier:nil handler:^(__kindof UIAction* a) {
				[self confirmUninstallApp:info];
			}]
		]];
		[actions addObject:destructive];
		return [UIMenu menuWithTitle:@"" children:actions];
	}];
}

- (UISwipeActionsConfiguration*)tableView:(UITableView*)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath*)indexPath
{
	NSArray<TSAppInfo*>* list = [self filteredAppInfos];
	if(indexPath.row >= (NSInteger)list.count) return nil;
	TSAppInfo* info = list[indexPath.row];

	UIContextualAction* uninstall = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"Uninstall" handler:^(UIContextualAction* action, UIView* sourceView, void (^completionHandler)(BOOL)) {
		[self confirmUninstallApp:info];
		completionHandler(YES);
	}];
	uninstall.image = [UIImage systemImageNamed:@"trash"];

	UIContextualAction* entitle = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:@"Entitlements" handler:^(UIContextualAction* action, UIView* sourceView, void (^completionHandler)(BOOL)) {
		[self showEntitlementManagerForAppInfo:info];
		completionHandler(YES);
	}];
	entitle.image = [UIImage systemImageNamed:@"key.fill"];
	entitle.backgroundColor = [UIColor systemGreenColor];

	return [UISwipeActionsConfiguration configurationWithActions:@[uninstall, entitle]];
}

- (UISwipeActionsConfiguration*)tableView:(UITableView*)tableView leadingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath*)indexPath
{
	NSArray<TSAppInfo*>* list = [self filteredAppInfos];
	if(indexPath.row >= (NSInteger)list.count) return nil;
	TSAppInfo* info = list[indexPath.row];

	UIContextualAction* open = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:@"Open" handler:^(UIContextualAction* action, UIView* sourceView, void (^completionHandler)(BOOL)) {
		[self openApp:info enableJIT:NO];
		completionHandler(YES);
	}];
	open.image = [UIImage systemImageNamed:@"arrow.up.forward.app"];
	open.backgroundColor = [UIColor systemGreenColor];

	return [UISwipeActionsConfiguration configurationWithActions:@[open]];
}

#pragma mark - Actions

- (void)openApp:(TSAppInfo*)info enableJIT:(BOOL)enableJIT
{
	TSApplicationsManager* appsManager = [TSApplicationsManager sharedInstance];
	NSString* appId = [info bundleIdentifier];
	BOOL didOpen = [appsManager openApplicationWithBundleID:appId];

	if(!didOpen)
	{
		NSString* failMessage = @"";
		if([[info registrationState] isEqualToString:@"User"])
		{
			failMessage = @"This app was not able to launch because it has a \"User\" registration state, register it as \"System\" and try again.";
		}
		UIAlertController* alert = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Failed to open %@", appId] message:failMessage preferredStyle:UIAlertControllerStyleAlert];
		[alert addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
		[TSPresentationDelegate presentViewController:alert animated:YES completion:nil];
	}
	else if(enableJIT)
	{
		int ret = [appsManager enableJITForBundleID:appId];
		if(ret != 0)
		{
			UIAlertController* alert = [UIAlertController alertControllerWithTitle:@"Error" message:[NSString stringWithFormat:@"Error enabling JIT: trollstorehelper returned %d", ret] preferredStyle:UIAlertControllerStyleAlert];
			[alert addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleDefault handler:nil]];
			[TSPresentationDelegate presentViewController:alert animated:YES completion:nil];
		}
	}
}

- (void)showEntitlementManagerForAppInfo:(TSAppInfo*)info
{
	TSEntitlementManagerController* entVC = [[TSEntitlementManagerController alloc] initWithAppInfo:info];
	UINavigationController* nav = [[UINavigationController alloc] initWithRootViewController:entVC];
	[TSPresentationDelegate presentViewController:nav animated:YES completion:nil];
}

- (void)confirmUninstallApp:(TSAppInfo*)info
{
	NSString* appName = [info displayName] ?: @"this app";
	UIAlertController* confirm = [UIAlertController alertControllerWithTitle:@"Uninstall App?" message:[NSString stringWithFormat:@"Uninstalling '%@' will delete the app and its data.", appName] preferredStyle:UIAlertControllerStyleAlert];
	[confirm addAction:[UIAlertAction actionWithTitle:@"Uninstall" style:UIAlertActionStyleDestructive handler:^(UIAlertAction* action) {
		TSApplicationsManager* appsManager = [TSApplicationsManager sharedInstance];
		NSString* appId = [info bundleIdentifier];
		if(appId) [appsManager uninstallApp:appId];
		else [appsManager uninstallAppByPath:[info bundlePath]];
	}]];
	[confirm addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
	[self presentViewController:confirm animated:YES completion:nil];
}

#pragma mark - Search

- (void)updateSearchResultsForSearchController:(UISearchController*)searchController
{
	_searchKey = searchController.searchBar.text;
	[self.tableView reloadData];
}

#pragma mark - Document picker

- (void)documentPicker:(UIDocumentPickerViewController*)controller didPickDocumentsAtURLs:(NSArray<NSURL*>*)urls
{
	NSString* pathToIPA = urls.firstObject.path;
	if(pathToIPA)
	{
		[TSInstallationController presentInstallationAlertIfEnabledForFile:pathToIPA isRemoteInstall:NO completion:nil];
	}
}

#pragma mark - LSApplicationWorkspace observer

- (void)purgeCachedIconsForApps:(NSArray<LSApplicationProxy*>*)apps
{
	for(LSApplicationProxy* appProxy in apps)
	{
		NSString* appId = appProxy.bundleIdentifier;
		if(appId && _cachedIcons[appId]) [_cachedIcons removeObjectForKey:appId];
	}
}

- (void)applicationsDidInstall:(NSArray<LSApplicationProxy*>*)apps
{
	[self purgeCachedIconsForApps:apps];
	[self reloadAppsAsync];
}

- (void)applicationsDidUninstall:(NSArray<LSApplicationProxy*>*)apps
{
	[self purgeCachedIconsForApps:apps];
	[self reloadAppsAsync];
}

@end

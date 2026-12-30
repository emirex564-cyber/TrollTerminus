#import "TSRootViewController.h"
#import "TSAppTableViewController.h"
#import "TSSettingsListController.h"
#import "TSUtil.h"
#import <TSPresentationDelegate.h>

static UIColor* TSRootTintColor(void)
{
	return [UIColor systemGreenColor];
}

@implementation TSRootViewController

- (void)loadView
{
	[super loadView];
	TSLLaunchLog(@"root loadView: begin");
	@try {
		TSAppTableViewController* appTableVC = [[TSAppTableViewController alloc] init];
		appTableVC.title = @"Apps";
		TSLLaunchLog(@"root loadView: apps tab ready");

		TSSettingsListController* settingsListVC = [[TSSettingsListController alloc] init];
		settingsListVC.title = @"Settings";
		TSLLaunchLog(@"root loadView: settings tab ready");

		UINavigationController* appNavigationController = [[UINavigationController alloc] initWithRootViewController:appTableVC];
		UINavigationController* settingsNavigationController = [[UINavigationController alloc] initWithRootViewController:settingsListVC];

		appNavigationController.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Apps" image:[UIImage systemImageNamed:@"square.stack.3d.up.fill"] selectedImage:[UIImage systemImageNamed:@"square.stack.3d.up.fill"]];
		settingsNavigationController.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Settings" image:[UIImage systemImageNamed:@"gear"] selectedImage:[UIImage systemImageNamed:@"gear"]];
		appNavigationController.navigationBar.prefersLargeTitles = YES;
		settingsNavigationController.navigationBar.prefersLargeTitles = YES;

		self.viewControllers = @[appNavigationController, settingsNavigationController];
		self.selectedIndex = 0;
		TSLLaunchLog(@"root loadView: tabs attached");
	} @catch (NSException* e) {
		TSLLaunchLog([NSString stringWithFormat:@"root loadView failed: %@ - %@", e.name, e.reason]);
		UIViewController* fallback = [[UIViewController alloc] init];
		fallback.view.backgroundColor = [UIColor systemBackgroundColor];
		self.viewControllers = @[fallback];
	}
}

- (void)viewDidLoad
{
	[super viewDidLoad];

	TSPresentationDelegate.presentationViewController = self;
	self.tabBar.tintColor = TSRootTintColor();
	if(@available(iOS 13.0, *))
	{
		UITabBarAppearance* appearance = [[UITabBarAppearance alloc] init];
		[appearance configureWithDefaultBackground];
		appearance.stackedLayoutAppearance.selected.iconColor = TSRootTintColor();
		appearance.stackedLayoutAppearance.selected.titleTextAttributes = @{ NSForegroundColorAttributeName : TSRootTintColor() };
		self.tabBar.standardAppearance = appearance;
		if(@available(iOS 15.0, *))
		{
			self.tabBar.scrollEdgeAppearance = appearance;
		}

		UINavigationBarAppearance* navAppearance = [[UINavigationBarAppearance alloc] init];
		[navAppearance configureWithDefaultBackground];
		for(UIViewController* vc in self.viewControllers)
		{
			if([vc isKindOfClass:[UINavigationController class]])
			{
				UINavigationController* nav = (UINavigationController*)vc;
				nav.navigationBar.standardAppearance = navAppearance;
				nav.navigationBar.scrollEdgeAppearance = navAppearance;
				nav.navigationBar.compactAppearance = navAppearance;
				nav.navigationBar.tintColor = TSRootTintColor();
			}
		}
	}
	TSLLaunchLog(@"root viewDidLoad: appearance applied");
}

@end

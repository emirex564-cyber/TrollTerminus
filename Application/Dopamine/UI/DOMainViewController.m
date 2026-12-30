//
//  DOMainViewController.m
//  Dopamine
//
//  Created by tomt000 on 08/01/2024.
//

#import "DOMainViewController.h"
#import "DOUIManager.h"
#import "DOEnvironmentManager.h"
#import "DOJailbreaker.h"
#import "DOGlobalAppearance.h"
#import "DOActionMenuButton.h"
#import "DOUpdateViewController.h"
#import "DOLogCrashViewController.h"
#import <pthread.h>
#import <sys/sysctl.h>
#import <libjailbreak/libjailbreak.h>
#import <CoreServices/LSApplicationProxy.h>
#import <objc/message.h>

@interface TTQuickTile : UIControl
@end

@implementation TTQuickTile

- (instancetype)initWithAction:(UIAction *)action tint:(UIColor *)tint
{
    self = [super init];
    if (self) {
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.065];
        self.layer.cornerRadius = 18.0;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;

        UIView *iconBg = [[UIView alloc] init];
        iconBg.translatesAutoresizingMaskIntoConstraints = NO;
        iconBg.backgroundColor = [tint colorWithAlphaComponent:0.18];
        iconBg.layer.cornerRadius = 10.0;
        iconBg.layer.cornerCurve = kCACornerCurveContinuous;
        iconBg.userInteractionEnabled = NO;
        [self addSubview:iconBg];

        UIImageView *icon = [[UIImageView alloc] initWithImage:action.image];
        icon.tintColor = tint;
        icon.contentMode = UIViewContentModeScaleAspectFit;
        icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightSemibold];
        icon.translatesAutoresizingMaskIntoConstraints = NO;
        icon.userInteractionEnabled = NO;
        [iconBg addSubview:icon];

        UILabel *label = [[UILabel alloc] init];
        label.text = action.title;
        label.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        label.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
        label.textAlignment = NSTextAlignmentCenter;
        label.adjustsFontSizeToFitWidth = YES;
        label.minimumScaleFactor = 0.75;
        label.userInteractionEnabled = NO;
        label.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:label];

        [NSLayoutConstraint activateConstraints:@[
            [iconBg.topAnchor constraintEqualToAnchor:self.topAnchor constant:11],
            [iconBg.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [iconBg.widthAnchor constraintEqualToConstant:30],
            [iconBg.heightAnchor constraintEqualToConstant:30],
            [icon.centerXAnchor constraintEqualToAnchor:iconBg.centerXAnchor],
            [icon.centerYAnchor constraintEqualToAnchor:iconBg.centerYAnchor],
            [icon.widthAnchor constraintEqualToConstant:18],
            [icon.heightAnchor constraintEqualToConstant:18],
            [label.topAnchor constraintEqualToAnchor:iconBg.bottomAnchor constant:6],
            [label.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:4],
            [label.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-4],
        ]];

        [self addAction:action forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (void)setEnabled:(BOOL)enabled
{
    [super setEnabled:enabled];
    self.alpha = enabled ? 1.0 : 0.32;
    self.userInteractionEnabled = enabled;
}

@end

#pragma mark - TrollStore Lite panel

@interface TTTrollStoreViewController : UIViewController
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *detailLabel;
@property (nonatomic, strong) UITextView *logView;
@property (nonatomic, strong) UIButton *openButton;
@end

@implementation TTTrollStoreViewController

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.view.backgroundColor = [UIColor colorWithRed:0.035 green:0.085 blue:0.062 alpha:0.97];
    self.view.layer.cornerRadius = 18.0;
    self.view.layer.cornerCurve = kCACornerCurveContinuous;
    self.view.layer.masksToBounds = YES;
    self.view.layer.borderWidth = 1.0;
    self.view.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;

    UIView *header = [[UIView alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:header];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.translatesAutoresizingMaskIntoConstraints = NO;
    [back setImage:[UIImage systemImageNamed:@"chevron.backward" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:18 weight:UIImageSymbolWeightSemibold]] forState:UIControlStateNormal];
    back.tintColor = [UIColor colorWithWhite:1.0 alpha:0.65];
    [back addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:back];

    UILabel *title = [[UILabel alloc] init];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.text = @"TrollStore Lite";
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    title.textColor = [UIColor whiteColor];
    title.textAlignment = NSTextAlignmentCenter;
    [header addSubview:title];

    UIView *border = [[UIView alloc] init];
    border.translatesAutoresizingMaskIntoConstraints = NO;
    border.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    [header addSubview:border];

    [NSLayoutConstraint activateConstraints:@[
        [header.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:4],
        [header.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [header.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [header.heightAnchor constraintEqualToConstant:52],
        [back.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:8],
        [back.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [back.widthAnchor constraintEqualToConstant:36],
        [back.heightAnchor constraintEqualToConstant:36],
        [title.centerXAnchor constraintEqualToAnchor:header.centerXAnchor],
        [title.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [border.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:16],
        [border.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-16],
        [border.bottomAnchor constraintEqualToAnchor:header.bottomAnchor],
        [border.heightAnchor constraintEqualToConstant:1],
    ]];

    UIScrollView *scrollView = [[UIScrollView alloc] init];
    scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    scrollView.alwaysBounceVertical = YES;
    scrollView.showsVerticalScrollIndicator = NO;
    [self.view addSubview:scrollView];
    [NSLayoutConstraint activateConstraints:@[
        [scrollView.topAnchor constraintEqualToAnchor:header.bottomAnchor],
        [scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentFill;
    stack.spacing = 10;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scrollView addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.topAnchor constant:16],
        [stack.bottomAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.leadingAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.trailingAnchor constant:-16],
    ]];

    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"shippingbox.fill"]];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.tintColor = [DOGlobalAppearance accentColor];
    [icon.heightAnchor constraintEqualToConstant:44].active = YES;
    [stack addArrangedSubview:icon];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightHeavy];
    self.statusLabel.textColor = [UIColor whiteColor];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.numberOfLines = 0;
    [stack addArrangedSubview:self.statusLabel];

    self.detailLabel = [[UILabel alloc] init];
    self.detailLabel.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    self.detailLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.6];
    self.detailLabel.textAlignment = NSTextAlignmentCenter;
    self.detailLabel.numberOfLines = 0;
    [stack addArrangedSubview:self.detailLabel];

    self.openButton = [self makeRowButton:@"Open TrollStore Lite" image:@"arrow.up.right.square" action:@selector(openTapped)];
    [stack addArrangedSubview:self.openButton];
    [stack addArrangedSubview:[self makeRowButton:@"Reinstall TrollStore Lite" image:@"arrow.down.circle" action:@selector(reinstallTapped)]];
    [stack addArrangedSubview:[self makeRowButton:@"Refresh Icons (uicache)" image:@"arrow.clockwise" action:@selector(refreshTapped)]];
    [stack addArrangedSubview:[self makeRowButton:@"Respring" image:@"heart.text.square" action:@selector(respringTapped)]];
    UIButton *removeBtn = [self makeRowButton:@"Remove TrollStore" image:@"trash" action:@selector(removeTapped)];
    [removeBtn setTitleColor:[UIColor systemRedColor] forState:UIControlStateNormal];
    removeBtn.tintColor = [UIColor systemRedColor];
    [stack addArrangedSubview:removeBtn];

    UILabel *logTitle = [[UILabel alloc] init];
    logTitle.text = @"INSTALL LOG";
    logTitle.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];
    logTitle.textColor = [UIColor colorWithWhite:1.0 alpha:0.45];
    [stack addArrangedSubview:logTitle];

    self.logView = [[UITextView alloc] init];
    self.logView.editable = NO;
    self.logView.selectable = YES;
    self.logView.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
    self.logView.textColor = [UIColor colorWithWhite:0.92 alpha:0.95];
    self.logView.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightRegular];
    self.logView.layer.cornerRadius = 12.0;
    self.logView.layer.cornerCurve = kCACornerCurveContinuous;
    self.logView.textContainerInset = UIEdgeInsetsMake(10, 8, 10, 8);
    [self.logView.heightAnchor constraintEqualToConstant:190].active = YES;
    [stack addArrangedSubview:self.logView];

    [self reloadStatus];
}

- (UIButton *)makeRowButton:(NSString *)title image:(NSString *)symbol action:(SEL)action
{
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    btn.contentEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 14);
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:[DOGlobalAppearance accentColor] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [btn setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    btn.tintColor = [DOGlobalAppearance accentColor];
    btn.imageEdgeInsets = UIEdgeInsetsMake(0, 0, 0, 10);
    btn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.065];
    btn.layer.cornerRadius = 14.0;
    btn.layer.cornerCurve = kCACornerCurveContinuous;
    [btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [btn.heightAnchor constraintEqualToConstant:48].active = YES;
    return btn;
}

- (void)reloadStatus
{
    BOOL isJailbroken = [[DOEnvironmentManager sharedManager] isJailbroken];
    LSApplicationProxy *proxy = [LSApplicationProxy applicationProxyForIdentifier:@"com.opa334.TrollStoreLite"];
    NSString *defaultPath = @"/var/jb/Applications/TrollStoreLite.app";
    BOOL bundleThere = [[NSFileManager defaultManager] fileExistsAtPath:[defaultPath stringByAppendingPathComponent:@"Info.plist"]];
    BOOL proxyPathExists = proxy.bundleURL.path.length > 0 && [[NSFileManager defaultManager] fileExistsAtPath:proxy.bundleURL.path];
    BOOL lsRegistered = proxyPathExists || (bundleThere && (proxy.installed || proxy.bundleURL != nil));
    BOOL registered = bundleThere || proxyPathExists;
    if (!isJailbroken) {
        self.statusLabel.text = @"Not Installed Yet";
        self.statusLabel.textColor = [UIColor systemOrangeColor];
    } else if (registered) {
        self.statusLabel.text = @"Installed TrollStore";
        self.statusLabel.textColor = [DOGlobalAppearance accentColor];
    } else {
        self.statusLabel.text = @"Not Registered Yet";
        self.statusLabel.textColor = [UIColor systemOrangeColor];
    }
    self.detailLabel.text = [NSString stringWithFormat:@"Bundle ID: com.opa334.TrollStoreLite\nLaunchServices: %@", registered ? (lsRegistered ? @"registered" : @"registration pending") : @"not found"];
    self.openButton.enabled = registered;
    self.openButton.alpha = registered ? 1.0 : 0.4;
    NSString *log = [[DOEnvironmentManager sharedManager] trollStoreInstallLog];
    self.logView.text = log.length ? log : @"(no log yet — run Install TrollStore first)";
    if (log.length > 0) {
        [self.logView scrollRangeToVisible:NSMakeRange(log.length - 1, 1)];
    }
}

- (void)openTapped
{
    Class wsClass = NSClassFromString(@"LSApplicationWorkspace");
    if (wsClass) {
        id ws = ((id(*)(id, SEL))objc_msgSend)(wsClass, sel_registerName("defaultWorkspace"));
        if (ws) {
            ((BOOL(*)(id, SEL, id))objc_msgSend)(ws, sel_registerName("openApplicationWithBundleID:"), @"com.opa334.TrollStoreLite");
            return;
        }
    }
    [[UIApplication sharedApplication] openURL:[NSURL URLWithString:@"apple-magnifier://"] options:@{} completionHandler:nil];
}

- (void)showToast:(NSString *)text
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"TrollStore Lite" message:text preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self presentViewController:alert animated:YES completion:nil];
    });
}

- (void)reinstallTapped
{
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *err = [[DOEnvironmentManager sharedManager] installTrollStoreLiteNow];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self reloadStatus];
            [self showToast:err ? [NSString stringWithFormat:@"Install error: %@", err.localizedDescription] : @"TrollStore Lite reinstalled. See the log below."];
        });
    });
}

- (void)refreshTapped
{
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [[DOEnvironmentManager sharedManager] installTrollStoreLiteNow];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self reloadStatus];
            [self showToast:@"Icon cache refreshed (uicache). Respring if the icon is not visible yet."];
        });
    });
}

- (void)removeTapped
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Remove TrollStore?" message:@"TrollStore Lite will be uninstalled from the device. You can install it again with Install TrollStore." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Remove" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            NSError *err = [[DOEnvironmentManager sharedManager] removeTrollStoreLiteNow];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self reloadStatus];
                [self showToast:err ? [NSString stringWithFormat:@"Remove error: %@", err.localizedDescription] : @"TrollStore Lite removed."];
            });
        });
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)respringTapped
{
    [[DOEnvironmentManager sharedManager] respring];
}

- (void)dismiss
{
    [self.navigationController popViewControllerAnimated:YES];
}

@end

@interface DOMainViewController ()

@property DOJailbreakButton *jailbreakBtn;
@property NSArray<NSLayoutConstraint *> *jailbreakButtonConstraints;
@property DOActionMenuButton *updateButton;
@property UIView *quickTilesView;
@property(nonatomic) BOOL hideStatusBar;
@property(nonatomic) BOOL hideHomeIndicator;

@end

@implementation DOMainViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self setupStack];
}

static UIColor *TTTileTint(NSInteger idx)
{
    switch (idx % 4) {
        case 0: return [UIColor colorWithRed:0.30 green:0.89 blue:0.53 alpha:1.0];
        case 1: return [UIColor colorWithRed:0.22 green:0.78 blue:0.86 alpha:1.0];
        case 2: return [UIColor colorWithRed:0.98 green:0.72 blue:0.25 alpha:1.0];
        default: return [UIColor colorWithRed:0.78 green:0.55 blue:0.98 alpha:1.0];
    }
}

- (UIView *)makeStatusCardWithSupported:(BOOL)supported stateText:(NSString *)stateText statusText:(NSString *)statusText
{
    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    card.layer.cornerRadius = 15.0;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.07].CGColor;

    UIView *dot = [[UIView alloc] init];
    dot.translatesAutoresizingMaskIntoConstraints = NO;
    dot.layer.cornerRadius = 4.0;
    dot.backgroundColor = supported ? [DOGlobalAppearance accentColor] : [UIColor systemOrangeColor];
    dot.layer.shadowColor = dot.backgroundColor.CGColor;
    dot.layer.shadowOpacity = 0.9;
    dot.layer.shadowRadius = 5.0;
    dot.layer.shadowOffset = CGSizeZero;
    [card addSubview:dot];

    UILabel *title = [[UILabel alloc] init];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.text = [NSString stringWithFormat:DOLocalizedString(@"TT_Status_Format"), [[DOEnvironmentManager sharedManager] systemVersion], stateText];
    title.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    title.textColor = [UIColor whiteColor];
    [card addSubview:title];

    UILabel *sub = [[UILabel alloc] init];
    sub.translatesAutoresizingMaskIntoConstraints = NO;
    sub.text = statusText;
    sub.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    sub.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    sub.numberOfLines = 2;
    [card addSubview:sub];

    [NSLayoutConstraint activateConstraints:@[
        [dot.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:15],
        [dot.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
        [dot.widthAnchor constraintEqualToConstant:8],
        [dot.heightAnchor constraintEqualToConstant:8],
        [title.leadingAnchor constraintEqualToAnchor:dot.trailingAnchor constant:10],
        [title.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12],
        [title.topAnchor constraintEqualToAnchor:card.topAnchor constant:10],
        [sub.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
        [sub.trailingAnchor constraintEqualToAnchor:title.trailingAnchor],
        [sub.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:2],
        [sub.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-10],
    ]];
    return card;
}

-(void)setupStack
{
    DOEnvironmentManager *envManager = [DOEnvironmentManager sharedManager];

    UIStackView *stackView = [[UIStackView alloc] init];
    [stackView setAxis:UILayoutConstraintAxisVertical];
    [stackView setAlignment:UIStackViewAlignmentFill];
    [stackView setDistribution:UIStackViewDistributionFill];
    [stackView setSpacing:12];
    [stackView setTranslatesAutoresizingMaskIntoConstraints:NO];

    [self.view addSubview:stackView];

    int statusBarHeight = fmax(15, [[UIApplication sharedApplication] keyWindow].safeAreaInsets.top - 20);
    BOOL homeButton = [DOGlobalAppearance isHomeButtonDevice];

    [NSLayoutConstraint activateConstraints:@[
        [stackView.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor constant:statusBarHeight],
        [stackView.heightAnchor constraintEqualToAnchor:self.view.heightAnchor multiplier:homeButton ? 0.80 : 0.74]
    ]];

    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad)
    {
        NSLayoutConstraint *relativeWidthConstraint = [stackView.widthAnchor constraintEqualToAnchor:self.view.widthAnchor multiplier:0.8];
        relativeWidthConstraint.priority = UILayoutPriorityDefaultHigh;
        NSLayoutConstraint *maxWidthConstraint = [stackView.widthAnchor constraintLessThanOrEqualToConstant:UI_IPAD_MAX_WIDTH];
        maxWidthConstraint.priority = UILayoutPriorityRequired;

        [NSLayoutConstraint activateConstraints:@[
            relativeWidthConstraint,
            maxWidthConstraint,
            [stackView.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor]
        ]];
    }
    else
    {
        [NSLayoutConstraint activateConstraints:@[
            [stackView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:22],
            [stackView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-22],
        ]];
    }

    // ---- Header (brand + status card) ----
    UIView *headerView = [[UIView alloc] init];
    headerView.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *brandRow = [[UIStackView alloc] init];
    brandRow.axis = UILayoutConstraintAxisHorizontal;
    brandRow.alignment = UIStackViewAlignmentCenter;
    brandRow.spacing = 12;
    brandRow.translatesAutoresizingMaskIntoConstraints = NO;

    UIImageView *logoView = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"ZenmineLogo"]];
    logoView.translatesAutoresizingMaskIntoConstraints = NO;
    logoView.contentMode = UIViewContentModeScaleAspectFill;
    logoView.clipsToBounds = YES;
    logoView.layer.cornerRadius = 15.0;
    logoView.layer.cornerCurve = kCACornerCurveContinuous;
    logoView.layer.borderWidth = 1.5;
    logoView.layer.borderColor = [[DOGlobalAppearance accentColor] colorWithAlphaComponent:0.6].CGColor;
    [logoView.widthAnchor constraintEqualToConstant:54].active = YES;
    [logoView.heightAnchor constraintEqualToConstant:54].active = YES;

    UIStackView *brandText = [[UIStackView alloc] init];
    brandText.axis = UILayoutConstraintAxisVertical;
    brandText.alignment = UIStackViewAlignmentLeading;
    brandText.spacing = 2;
    brandText.translatesAutoresizingMaskIntoConstraints = NO;

    UIImage *wordmarkImage = [UIImage imageNamed:@"Zenmine"];
    UIImageView *wordmark = [[UIImageView alloc] initWithImage:wordmarkImage];
    wordmark.translatesAutoresizingMaskIntoConstraints = NO;
    wordmark.contentMode = UIViewContentModeScaleAspectFit;
    if (wordmarkImage.size.height > 0) {
        [wordmark.heightAnchor constraintEqualToConstant:25].active = YES;
        [wordmark.widthAnchor constraintEqualToAnchor:wordmark.heightAnchor multiplier:wordmarkImage.size.width / wordmarkImage.size.height].active = YES;
    }

    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.text = DOLocalizedString(@"TT_Subtitle");
    subtitle.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    subtitle.textColor = [[DOGlobalAppearance accentColor] colorWithAlphaComponent:0.95];

    [brandText addArrangedSubview:wordmark];
    [brandText addArrangedSubview:subtitle];
    [brandRow addArrangedSubview:logoView];
    [brandRow addArrangedSubview:brandText];

    NSString *supportError = [envManager supportError];
    BOOL supported = supportError == nil && [envManager isSupported];
    BOOL isJailbroken = [envManager isJailbroken] || [envManager isJailbrokenWithOtherJailbreak];
    NSString *stateText = supported ? (isJailbroken ? DOLocalizedString(@"TT_Jailbroken") : DOLocalizedString(@"TT_Ready")) : DOLocalizedString(@"TT_Unsupported");
    UIView *statusCard = [self makeStatusCardWithSupported:supported stateText:stateText statusText:supportError ?: [envManager versionSupportString]];

    [headerView addSubview:brandRow];
    [headerView addSubview:statusCard];
    [NSLayoutConstraint activateConstraints:@[
        [brandRow.topAnchor constraintEqualToAnchor:headerView.topAnchor],
        [brandRow.leadingAnchor constraintEqualToAnchor:headerView.leadingAnchor],
        [brandRow.trailingAnchor constraintLessThanOrEqualToAnchor:headerView.trailingAnchor],
        [statusCard.topAnchor constraintEqualToAnchor:brandRow.bottomAnchor constant:14],
        [statusCard.leadingAnchor constraintEqualToAnchor:headerView.leadingAnchor],
        [statusCard.trailingAnchor constraintEqualToAnchor:headerView.trailingAnchor],
        [statusCard.bottomAnchor constraintEqualToAnchor:headerView.bottomAnchor],
    ]];
    [stackView addArrangedSubview:headerView];

    // ---- Quick action tiles ----
    UIAction *settingsAction = [UIAction actionWithTitle:@"TrollStore" image:[UIImage systemImageNamed:@"shippingbox.fill"] identifier:@"trollstore" handler:^(__kindof UIAction * _Nonnull action) {
        [self.navigationController pushViewController:[[TTTrollStoreViewController alloc] init] animated:YES];
    }];
    UIAction *respringAction = [UIAction actionWithTitle:DOLocalizedString(@"Menu_Restart_SpringBoard_Title") image:[UIImage systemImageNamed:@"arrow.clockwise"] identifier:@"respring" handler:^(__kindof UIAction * _Nonnull action) {
        [self fadeToBlack:^{
            [[DOEnvironmentManager sharedManager] respring];
        }];
    }];
    UIAction *rebootAction = [UIAction actionWithTitle:DOLocalizedString(@"Menu_Reboot_Userspace_Title") image:[UIImage systemImageNamed:@"power"] identifier:@"reboot-userspace" handler:^(__kindof UIAction * _Nonnull action) {
        [self fadeToBlack:^{
            [[DOEnvironmentManager sharedManager] rebootUserspace];
        }];
    }];
    UIAction *creditsAction = [UIAction actionWithTitle:DOLocalizedString(@"Menu_Credits_Title") image:[UIImage systemImageNamed:@"info"] identifier:@"credits" handler:^(__kindof UIAction * _Nonnull action) {
        [self.navigationController pushViewController:[[DOCreditsViewController alloc] init] animated:YES];
    }];

    TTQuickTile *settingsTile = [[TTQuickTile alloc] initWithAction:settingsAction tint:TTTileTint(0)];
    settingsTile.accessibilityLabel = @"TrollStore Lite panel";
    TTQuickTile *respringTile = [[TTQuickTile alloc] initWithAction:respringAction tint:TTTileTint(1)];
    TTQuickTile *rebootTile = [[TTQuickTile alloc] initWithAction:rebootAction tint:TTTileTint(2)];
    TTQuickTile *creditsTile = [[TTQuickTile alloc] initWithAction:creditsAction tint:TTTileTint(3)];
    respringTile.enabled = [envManager isJailbroken];
    rebootTile.enabled = [envManager isJailbroken];

    UIStackView *tileRow1 = [[UIStackView alloc] initWithArrangedSubviews:@[settingsTile, respringTile]];
    tileRow1.axis = UILayoutConstraintAxisHorizontal;
    tileRow1.distribution = UIStackViewDistributionFillEqually;
    tileRow1.spacing = 10;
    tileRow1.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *tileRow2 = [[UIStackView alloc] initWithArrangedSubviews:@[rebootTile, creditsTile]];
    tileRow2.axis = UILayoutConstraintAxisHorizontal;
    tileRow2.distribution = UIStackViewDistributionFillEqually;
    tileRow2.spacing = 10;
    tileRow2.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *tiles = [[UIStackView alloc] initWithArrangedSubviews:@[tileRow1, tileRow2]];
    tiles.axis = UILayoutConstraintAxisVertical;
    tiles.spacing = 10;
    tiles.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [tileRow1.heightAnchor constraintEqualToConstant:78],
        [tileRow2.heightAnchor constraintEqualToConstant:78],
    ]];
    self.quickTilesView = tiles;
    [stackView addArrangedSubview:tiles];

    // flexible spacer pushes the CTA to the bottom
    UIView *spacer = [[UIView alloc] init];
    [spacer setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
    [spacer setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
    [stackView addArrangedSubview:spacer];

    UILabel *hint = [[UILabel alloc] init];
    hint.text = DOLocalizedString(@"TT_Store_Hint");
    hint.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    hint.textColor = [UIColor colorWithWhite:1.0 alpha:0.42];
    hint.textAlignment = NSTextAlignmentCenter;
    [stackView addArrangedSubview:hint];

    UIView *buttonPlaceHolder = [[UIView alloc] init];
    [buttonPlaceHolder setTranslatesAutoresizingMaskIntoConstraints:NO];
    [stackView addArrangedSubview:buttonPlaceHolder];
    [NSLayoutConstraint activateConstraints:@[
        [buttonPlaceHolder.heightAnchor constraintEqualToConstant:62]
    ]];

    //Jailbreak Button
    NSString *jailbreakButtonTitle = [self jailbreakButtonTitle];

    UIImage *jailbreakButtonImage;
    if (supported)
        jailbreakButtonImage = [UIImage systemImageNamed:@"shippingbox.fill" withConfiguration:[DOGlobalAppearance smallIconImageConfiguration]];
    else
        jailbreakButtonImage = [UIImage systemImageNamed:@"lock.slash" withConfiguration:[DOGlobalAppearance smallIconImageConfiguration]];

    self.jailbreakBtn = [[DOJailbreakButton alloc] initWithAction: [UIAction actionWithTitle:jailbreakButtonTitle image:jailbreakButtonImage identifier:@"jailbreak" handler:^(__kindof UIAction * _Nonnull action) {
        [self.quickTilesView setUserInteractionEnabled:NO];
        [UIView animateWithDuration:0.3 animations:^{
            self.quickTilesView.alpha = 0.0;
            self.quickTilesView.transform = CGAffineTransformMakeScale(0.92, 0.92);
            hint.alpha = 0.0;
        }];
        [self.jailbreakBtn expandButton: self.jailbreakButtonConstraints];

        self.updateButton.userInteractionEnabled = NO;
        [UIView animateWithDuration:0.75 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:2.0  options: UIViewAnimationOptionCurveEaseInOut animations:^{
            [headerView setTransform:CGAffineTransformMakeTranslation(0, -25)];
            self.updateButton.alpha = 0;
        } completion:nil];

        [self startJailbreak];

    }]];
    self.jailbreakBtn.enabled = !isJailbroken && supported;

    [self.view addSubview:self.jailbreakBtn];

    [NSLayoutConstraint activateConstraints:(self.jailbreakButtonConstraints = @[
        [self.jailbreakBtn.leadingAnchor constraintEqualToAnchor:stackView.leadingAnchor],
        [self.jailbreakBtn.trailingAnchor constraintEqualToAnchor:stackView.trailingAnchor],
        [self.jailbreakBtn.heightAnchor constraintEqualToAnchor:buttonPlaceHolder.heightAnchor],
        [self.jailbreakBtn.centerYAnchor constraintEqualToAnchor:buttonPlaceHolder.centerYAnchor]
    ])];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 0.1 * NSEC_PER_SEC), dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
        if ([[DOUIManager sharedInstance] environmentUpdateAvailable])
        {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self setupUpdateAvailable:YES];
            });
        }
        else if ([[DOUIManager sharedInstance] isUpdateAvailable])
        {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self setupUpdateAvailable:NO];
            });
        }
    });
}

- (NSString *)jailbreakButtonTitle
{
    BOOL isJailbroken = [[DOEnvironmentManager sharedManager] isJailbroken];
    BOOL isSupported = [[DOEnvironmentManager sharedManager] isSupported];
    BOOL removeJailbreakEnabled = [[DOPreferenceManager sharedManager] boolPreferenceValueForKey:@"removeJailbreakEnabled" fallback:NO];

    NSString *jailbreakButtonTitle = DOLocalizedString(@"Button_Jailbreak_Title");
    if (!isSupported)
        jailbreakButtonTitle = DOLocalizedString(@"Unsupported");
    else if (isJailbroken)
        jailbreakButtonTitle = DOLocalizedString(@"Status_Title_Jailbroken");
    else if (removeJailbreakEnabled)
        jailbreakButtonTitle = DOLocalizedString(@"Button_Remove_Jailbreak");
    
    return jailbreakButtonTitle;
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    [self.jailbreakBtn.button setTitle:[self jailbreakButtonTitle] forState:UIControlStateNormal];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
        [[DOEnvironmentManager sharedManager] ensureTrollStoreLite];
    });
}

- (void)startJailbreak
{
    DOJailbreaker *jailbreaker = [[DOJailbreaker alloc] init];

    [[DOUIManager sharedInstance] startLogCapture];
    
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
        if ([jailbreaker contiguousMappingWorkaroundNeeded]) {
            
            cpu_subtype_t cpuFamily = 0;
            size_t cpuFamilySize = sizeof(cpuFamily);
            sysctlbyname("hw.cpufamily", &cpuFamily, &cpuFamilySize, NULL, 0);
            NSString *workaroundMessage = DOLocalizedString(@"Respring_Required_Message");
            if (cpuFamily == CPUFAMILY_ARM_TYPHOON) {
                workaroundMessage = [workaroundMessage stringByAppendingString:[NSString stringWithFormat:@"\n\n%@", DOLocalizedString(@"Respring_Required_Notice_A8")]];
            }

            UIAlertController *contiguousMappingWorkaroundAlertController = [UIAlertController alertControllerWithTitle:DOLocalizedString(@"Respring_Required") message:workaroundMessage preferredStyle:UIAlertControllerStyleAlert];
            
            UIAlertAction *cancelAction = [UIAlertAction actionWithTitle:DOLocalizedString(@"Respring_Cancel") style:UIAlertActionStyleCancel handler:^(UIAlertAction * _Nonnull action) {
                exit(0);
            }];
            
            UIAlertAction *workaroundAction = [UIAlertAction actionWithTitle:DOLocalizedString(@"Apply_Workaround") style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                [jailbreaker applyContiguousMappingWorkaround];
            }];
            
            [contiguousMappingWorkaroundAlertController addAction:cancelAction];
            [contiguousMappingWorkaroundAlertController addAction:workaroundAction];
            contiguousMappingWorkaroundAlertController.preferredAction = workaroundAction;

            dispatch_async(dispatch_get_main_queue(), ^{
                [self presentViewController:contiguousMappingWorkaroundAlertController animated:YES completion:nil];
            });
            return;
        }

        //We need to get the preconfig mutex to start the jailbreak (self.jailbreakBtn.canStartJailbreak)
        [self.jailbreakBtn lockMutex];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.hideHomeIndicator = YES;
        });

        NSError *error;
        BOOL didRemove = NO;
        BOOL showLogs = YES;
        [jailbreaker runWithError:&error didRemoveJailbreak:&didRemove showLogs:&showLogs];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error && showLogs) {
                [[DOUIManager sharedInstance] sendLog:[NSString stringWithFormat:@"Jailbreak failed with error: %@", error] debug:NO];
                [self.navigationController pushViewController:[[DOLogCrashViewController alloc] initWithTitle:[error localizedDescription]] animated:YES];
            }
            else if (error && !showLogs) {
                // Used when there is an error that is explainable in such detail that additional logs are not needed
                UIAlertController *alertController = [UIAlertController alertControllerWithTitle:DOLocalizedString(@"Log_Error") message:[error localizedDescription] preferredStyle:UIAlertControllerStyleAlert];
                UIAlertAction *rebootAction = [UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Reboot") style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                    exec_cmd_trusted(JBROOT_PATH("/sbin/reboot"), NULL);
                }];
                [alertController addAction:rebootAction];
                [self presentViewController:alertController animated:YES completion:nil];
            }
            else if (didRemove) {
                UIAlertController *alertController = [UIAlertController alertControllerWithTitle:DOLocalizedString(@"Removed_Jailbreak_Alert_Title") message:DOLocalizedString(@"Removed_Jailbreak_Alert_Message") preferredStyle:UIAlertControllerStyleAlert];
                UIAlertAction *rebootAction = [UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Close") style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                    exit(0);
                }];
                [alertController addAction:rebootAction];
                [self presentViewController:alertController animated:YES completion:nil];
            }
            else {
                // No errors
                [[DOUIManager sharedInstance] completeJailbreak];
                [self fadeToBlack: ^{
                    [jailbreaker finalize];
                }];
            }
        });
        [self.jailbreakBtn unlockMutex];
    });
}

-(void)setupUpdateAvailable:(BOOL)environmentUpdate
{
    if (self.jailbreakBtn.didExpand)
        return;

    NSString *title = environmentUpdate ? DOLocalizedString(@"Button_Update_Environment") : DOLocalizedString(@"Button_Update_Available");
    
    NSString *releaseFrom = [[DOUIManager sharedInstance] getLaunchedReleaseTag];
    NSString *releaseTo = [[DOUIManager sharedInstance] getLatestReleaseTag];

    if (environmentUpdate)
    {
        releaseFrom = [[DOEnvironmentManager sharedManager] jailbrokenVersion];
        releaseTo = [[DOUIManager sharedInstance] getLaunchedReleaseTag];
    }

    self.updateButton = [DOActionMenuButton buttonWithAction:[UIAction actionWithTitle:title image:[UIImage systemImageNamed:@"arrow.down.circle" withConfiguration:[DOGlobalAppearance smallIconImageConfiguration]] identifier:@"update-available" handler:^(__kindof UIAction * _Nonnull action) {
        [self.navigationController pushViewController:[[DOUpdateViewController alloc] initFromTag:releaseFrom toTag:releaseTo] animated:YES];
    }] chevron:NO];

    self.updateButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.updateButton];

    [NSLayoutConstraint activateConstraints:@[
        [self.updateButton.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.updateButton.heightAnchor constraintEqualToConstant:30],
        [self.updateButton.bottomAnchor constraintEqualToAnchor:self.jailbreakBtn.topAnchor constant:[DOGlobalAppearance isHomeButtonDevice] ? -10 : -20]
    ]];

    [self.updateButton setTransform:CGAffineTransformMakeTranslation(0, 25)];
    [self.updateButton setAlpha:0];
    [UIView animateWithDuration:0.5 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:2.0  options: UIViewAnimationOptionCurveEaseInOut animations:^{
        [self.updateButton setTransform:CGAffineTransformIdentity];
        [self.updateButton setAlpha:1];
    } completion:nil];
}

-(void)simulateJailbreak
{
    // Let's simulate a "jailbreak" using grand central dispatch

    DOUIManager *uiManager = [DOUIManager sharedInstance];

    static BOOL didFinish = NO; //not thread safe lol
    

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [uiManager completeJailbreak];
        [uiManager sendLog:@"Rebooting Userspace" debug: NO];
        didFinish = YES;
        [self fadeToBlack: ^{

        }];
    });

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [NSThread sleepForTimeInterval:0.2];
        [uiManager sendLog:@"Launching kexploitd" debug: NO];
        [NSThread sleepForTimeInterval:0.5];
        [uiManager sendLog:@"Launching oobPCI" debug: NO];
        [NSThread sleepForTimeInterval:0.15];
        [uiManager sendLog:@"Gaining r/w" debug: NO];
        [NSThread sleepForTimeInterval:0.8];
        [uiManager sendLog:@"Patchfinding" debug: NO];
        NSArray *types = @[@"AMFI", @"PAC", @"KTRR", @"KPP", @"PPL", @"KPF", @"APRR", @"AMCC", @"PAN", @"PXN", @"ASLR", @"OPA"]; //Ever heard of the legendary opa bypass
        while (true)
        {
            [NSThread sleepForTimeInterval:0.6 * rand() / RAND_MAX];
            if (didFinish) break;
            NSString *type = types[arc4random_uniform((uint32_t)types.count)];
            [uiManager sendLog:[NSString stringWithFormat:@"Bypassing %@", type] debug: NO];
        }
    });
}

- (void)fadeToBlack:(void (^)(void))completion
{
    static bool didFade = false;
    if (didFade)
        return;
    didFade = true;
    UIView *mainView = self.parentViewController.view;
    float deviceCornerRadius = [[[UIScreen mainScreen] valueForKey:@"_displayCornerRadius"] floatValue];

    mainView.layer.cornerRadius = deviceCornerRadius;
    mainView.layer.cornerCurve = kCACornerCurveContinuous;
    mainView.layer.masksToBounds = YES;
    
    self.hideStatusBar = YES;

    [UIView animateWithDuration:0.5 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:2.0 options: UIViewAnimationOptionCurveEaseInOut animations:^{
        mainView.transform = CGAffineTransformMakeScale(0.9, 0.9);
        mainView.alpha = 0.0;
    } completion:^(BOOL success) {
        completion();
    }];
}

#pragma mark - Action Menu Delegate

- (BOOL)actionMenuShowsChevronForAction:(UIAction *)action
{
    if ([action.identifier isEqualToString:@"settings"] || [action.identifier isEqualToString:@"credits"]) return YES;
    return NO;
}

- (BOOL)actionMenuActionIsEnabled:(UIAction *)action
{
    if ([action.identifier isEqualToString:@"respring"] || [action.identifier isEqualToString:@"reboot-userspace"]) {
        return [[DOEnvironmentManager sharedManager] isJailbroken];
    }
    return YES;
}

#pragma mark - Status Bar

- (UIStatusBarStyle)preferredStatusBarStyle
{
    return UIStatusBarStyleLightContent;
}

- (BOOL)prefersStatusBarHidden
{
    return self.hideStatusBar;
}

- (BOOL)prefersHomeIndicatorAutoHidden
{
    return self.hideHomeIndicator;
}

- (void)setHideStatusBar:(BOOL)hideStatusBar
{
    _hideStatusBar = hideStatusBar;
    [self setNeedsStatusBarAppearanceUpdate];
}

- (void)setHideHomeIndicator:(BOOL)hideHomeIndicator
{
    _hideHomeIndicator = hideHomeIndicator;
    [self setNeedsUpdateOfHomeIndicatorAutoHidden];
}

@end

//
//  DOSettingsController.m
//  TrollTerminus
//
//  Native UIKit settings screen (does not depend on the private Preferences framework,
//  which is broken on iOS 27).
//

#import "DOSettingsController.h"
#import <Photos/Photos.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <libjailbreak/libjailbreak.h>
#import "DOUIManager.h"
#import "DOEnvironmentManager.h"
#import "DOExploitManager.h"
#import "DOExploit.h"
#import "DOThemeManager.h"
#import "DOPkgManagerPickerViewController.h"
#import "DOSceneDelegate.h"
#import "DOGlobalAppearance.h"
#import "DOLicenseViewController.h"

typedef NS_ENUM(NSInteger, TTRowStyle) {
    TTRowStyleSwitch = 0,
    TTRowStyleValue,
    TTRowStyleButton,
};

@interface TTSettingRow : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *iconName;
@property (nonatomic) TTRowStyle style;
@property (nonatomic) BOOL switchOn;
@property (nonatomic, copy) NSString *valueText;
@property (nonatomic, strong) NSArray<NSString *> *optionTitles;
@property (nonatomic, copy) void (^toggleHandler)(BOOL on);
@property (nonatomic, copy) void (^selectHandler)(void);
@property (nonatomic, copy) void (^optionHandler)(NSUInteger index);
@property (nonatomic) BOOL destructive;
@end

@implementation TTSettingRow
@end

@interface TTSettingRowView : UIControl
@property (nonatomic, strong) TTSettingRow *model;
@property (nonatomic, strong) UISwitch *toggle;
@property (nonatomic, copy) void (^onTap)(UIView *rowView);
@end

@implementation TTSettingRowView

- (instancetype)initWithModel:(TTSettingRow *)model
{
    self = [super init];
    if (self) {
        self.model = model;
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.backgroundColor = [UIColor clearColor];

        UIColor *tint = model.destructive ? [UIColor colorWithRed:1.0 green:0.40 blue:0.40 alpha:1.0] : [DOGlobalAppearance accentColor];

        UIView *iconBg = [[UIView alloc] init];
        iconBg.translatesAutoresizingMaskIntoConstraints = NO;
        iconBg.backgroundColor = [tint colorWithAlphaComponent:0.16];
        iconBg.layer.cornerRadius = 9.0;
        iconBg.layer.cornerCurve = kCACornerCurveContinuous;
        iconBg.userInteractionEnabled = NO;
        [self addSubview:iconBg];

        UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:model.iconName ?: @"circle"]];
        icon.translatesAutoresizingMaskIntoConstraints = NO;
        icon.tintColor = tint;
        icon.contentMode = UIViewContentModeScaleAspectFit;
        icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
        icon.userInteractionEnabled = NO;
        [iconBg addSubview:icon];

        UILabel *title = [[UILabel alloc] init];
        title.translatesAutoresizingMaskIntoConstraints = NO;
        title.text = model.title;
        title.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        title.textColor = model.destructive ? [UIColor colorWithRed:1.0 green:0.45 blue:0.45 alpha:1.0] : [UIColor colorWithWhite:1.0 alpha:0.95];
        title.numberOfLines = 2;
        title.userInteractionEnabled = NO;
        [self addSubview:title];

        [self addConstraint:[NSLayoutConstraint constraintWithItem:self attribute:NSLayoutAttributeHeight relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1.0 constant:52.0]];
        [NSLayoutConstraint activateConstraints:@[
            [iconBg.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:10],
            [iconBg.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [iconBg.widthAnchor constraintEqualToConstant:28],
            [iconBg.heightAnchor constraintEqualToConstant:28],
            [icon.centerXAnchor constraintEqualToAnchor:iconBg.centerXAnchor],
            [icon.centerYAnchor constraintEqualToAnchor:iconBg.centerYAnchor],
            [icon.widthAnchor constraintEqualToConstant:16],
            [icon.heightAnchor constraintEqualToConstant:16],
            [title.leadingAnchor constraintEqualToAnchor:iconBg.trailingAnchor constant:10],
            [title.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        ]];

        if (model.style == TTRowStyleSwitch) {
            UISwitch *sw = [[UISwitch alloc] init];
            sw.translatesAutoresizingMaskIntoConstraints = NO;
            sw.onTintColor = [DOGlobalAppearance accentColor];
            sw.on = model.switchOn;
            [sw addTarget:self action:@selector(switchChanged) forControlEvents:UIControlEventValueChanged];
            [self addSubview:sw];
            self.toggle = sw;
            [NSLayoutConstraint activateConstraints:@[
                [sw.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-10],
                [sw.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
                [title.trailingAnchor constraintLessThanOrEqualToAnchor:sw.leadingAnchor constant:-8],
            ]];
            [self addTarget:self action:@selector(rowTapped) forControlEvents:UIControlEventTouchUpInside];
        }
        else {
            UIImageView *chevron = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right"]];
            chevron.translatesAutoresizingMaskIntoConstraints = NO;
            chevron.tintColor = [UIColor colorWithWhite:1.0 alpha:0.32];
            chevron.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightSemibold];
            chevron.userInteractionEnabled = NO;
            [self addSubview:chevron];

            NSLayoutConstraint *titleTrail;
            if (model.style == TTRowStyleValue) {
                UILabel *value = [[UILabel alloc] init];
                value.translatesAutoresizingMaskIntoConstraints = NO;
                value.text = model.valueText ?: @"";
                value.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
                value.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
                value.textAlignment = NSTextAlignmentRight;
                value.adjustsFontSizeToFitWidth = YES;
                value.minimumScaleFactor = 0.7;
                value.userInteractionEnabled = NO;
                [self addSubview:value];
                [NSLayoutConstraint activateConstraints:@[
                    [value.trailingAnchor constraintEqualToAnchor:chevron.leadingAnchor constant:-6],
                    [value.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
                    [value.widthAnchor constraintLessThanOrEqualToConstant:190],
                ]];
                titleTrail = [title.trailingAnchor constraintLessThanOrEqualToAnchor:value.leadingAnchor constant:-8];
            }
            else {
                titleTrail = [title.trailingAnchor constraintLessThanOrEqualToAnchor:chevron.leadingAnchor constant:-8];
            }
            [NSLayoutConstraint activateConstraints:@[
                [chevron.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-12],
                [chevron.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
                titleTrail,
            ]];
            [self addTarget:self action:@selector(rowTapped) forControlEvents:UIControlEventTouchUpInside];
        }
    }
    return self;
}

- (void)switchChanged
{
    if (self.model.toggleHandler) self.model.toggleHandler(self.toggle.isOn);
}

- (void)rowTapped
{
    if (self.model.style == TTRowStyleSwitch && self.toggle) {
        [self.toggle setOn:!self.toggle.isOn animated:YES];
        [self switchChanged];
        return;
    }
    if (self.onTap) self.onTap(self);
}

- (void)setHighlighted:(BOOL)highlighted
{
    [super setHighlighted:highlighted];
    self.backgroundColor = highlighted ? [UIColor colorWithWhite:1.0 alpha:0.05] : [UIColor clearColor];
}

@end

@interface DOSettingsController () <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;
@property (nonatomic, copy) NSString *lastKnownTheme;
@end

@implementation DOSettingsController

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.lastKnownTheme = [[DOThemeManager sharedInstance] enabledTheme].key;
    self.view.backgroundColor = [UIColor colorWithRed:0.035 green:0.085 blue:0.062 alpha:0.97];
    self.view.layer.cornerRadius = 18.0;
    self.view.layer.cornerCurve = kCACornerCurveContinuous;
    self.view.layer.masksToBounds = YES;
    self.view.layer.borderWidth = 1.0;
    self.view.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;

    [self setupHeaderAndScroll];
    [self rebuildContent];
}

- (void)setupHeaderAndScroll
{
    UIView *header = [[UIView alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:header];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.translatesAutoresizingMaskIntoConstraints = NO;
    UIImage *backImage = [UIImage systemImageNamed:@"chevron.backward" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:18 weight:UIImageSymbolWeightSemibold]];
    [back setImage:backImage forState:UIControlStateNormal];
    back.tintColor = [UIColor colorWithWhite:1.0 alpha:0.65];
    [back addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:back];

    UILabel *title = [[UILabel alloc] init];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.text = DOLocalizedString(@"Menu_Settings_Title");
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

    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
    [self.view addSubview:self.scrollView];

    [NSLayoutConstraint activateConstraints:@[
        [self.scrollView.topAnchor constraintEqualToAnchor:header.bottomAnchor],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    self.contentStack = [[UIStackView alloc] init];
    self.contentStack.axis = UILayoutConstraintAxisVertical;
    self.contentStack.alignment = UIStackViewAlignmentFill;
    self.contentStack.spacing = 8;
    self.contentStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.contentStack];

    [NSLayoutConstraint activateConstraints:@[
        [self.contentStack.topAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.topAnchor constant:10],
        [self.contentStack.bottomAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.bottomAnchor constant:-24],
        [self.contentStack.leadingAnchor constraintEqualToAnchor:self.scrollView.frameLayoutGuide.leadingAnchor constant:16],
        [self.contentStack.trailingAnchor constraintEqualToAnchor:self.scrollView.frameLayoutGuide.trailingAnchor constant:-16],
    ]];
}

- (void)dismiss
{
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    [self applyThemeChangeIfNeeded];
}

- (void)applyThemeChangeIfNeeded
{
    DOTheme *theme = [[DOThemeManager sharedInstance] enabledTheme];
    if (self.lastKnownTheme && ![self.lastKnownTheme isEqualToString:theme.key]) {
        self.lastKnownTheme = theme.key;
        [DOSceneDelegate relaunch];
        NSString *icon = theme.icon;
        [[UIApplication sharedApplication] setAlternateIconName:(icon.length > 0 ? icon : nil) completionHandler:^(NSError * _Nullable error) {
            if (error) NSLog(@"Error changing app icon: %@", error);
        }];
        if ([DOEnvironmentManager sharedManager].isJailbroken) {
            dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
                [[DOEnvironmentManager sharedManager] updateBootLogo];
            });
        }
    }
}

#pragma mark - Content builders

- (void)addSectionTitle:(NSString *)text
{
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightHeavy];
    label.textColor = [[DOGlobalAppearance accentColor] colorWithAlphaComponent:0.9];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [self.contentStack addArrangedSubview:label];
    [self.contentStack setCustomSpacing:6 afterView:label];
}

- (void)addFooter:(NSString *)text
{
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightRegular];
    label.textColor = [UIColor colorWithWhite:1.0 alpha:0.42];
    label.numberOfLines = 0;
    [self.contentStack addArrangedSubview:label];
}

- (void)addCard:(NSArray<TTSettingRow *> *)rows
{
    UIStackView *card = [[UIStackView alloc] init];
    card.axis = UILayoutConstraintAxisVertical;
    card.alignment = UIStackViewAlignmentFill;
    card.spacing = 0;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.065];
    card.layer.cornerRadius = 16.0;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.masksToBounds = YES;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.06].CGColor;

    __weak typeof(self) weakSelf = self;
    for (NSUInteger i = 0; i < rows.count; i++) {
        TTSettingRow *model = rows[i];
        TTSettingRowView *rowView = [[TTSettingRowView alloc] initWithModel:model];
        rowView.onTap = ^(UIView *row) {
            if (model.style == TTRowStyleValue) {
                [weakSelf presentPickerForRow:model source:row];
            }
            else if (model.selectHandler) {
                model.selectHandler();
            }
        };
        [card addArrangedSubview:rowView];
        if (i + 1 < rows.count) {
            UIView *sepWrap = [[UIView alloc] init];
            sepWrap.translatesAutoresizingMaskIntoConstraints = NO;
            UIView *sep = [[UIView alloc] init];
            sep.translatesAutoresizingMaskIntoConstraints = NO;
            sep.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
            [sepWrap addSubview:sep];
            [NSLayoutConstraint activateConstraints:@[
                [sepWrap.heightAnchor constraintEqualToConstant:1],
                [sep.leadingAnchor constraintEqualToAnchor:sepWrap.leadingAnchor constant:48],
                [sep.trailingAnchor constraintEqualToAnchor:sepWrap.trailingAnchor],
                [sep.topAnchor constraintEqualToAnchor:sepWrap.topAnchor],
                [sep.bottomAnchor constraintEqualToAnchor:sepWrap.bottomAnchor],
            ]];
            [card addArrangedSubview:sepWrap];
        }
    }
    [self.contentStack addArrangedSubview:card];
    [self.contentStack setCustomSpacing:14 afterView:card];
}

- (void)presentPickerForRow:(TTSettingRow *)row source:(UIView *)source
{
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:row.title message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSUInteger i = 0; i < row.optionTitles.count; i++) {
        NSString *title = row.optionTitles[i];
        BOOL selected = row.valueText.length > 0 && [title isEqualToString:row.valueText];
        NSString *display = selected ? [title stringByAppendingString:@"  ✓"] : title;
        __weak typeof(self) weakSelf = self;
        [sheet addAction:[UIAlertAction actionWithTitle:display style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
            if (row.optionHandler) row.optionHandler(i);
            [weakSelf rebuildContent];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Cancel") style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = source;
    sheet.popoverPresentationController.sourceRect = source.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)rebuildContent
{
    for (UIView *view in [self.contentStack.arrangedSubviews copy]) {
        [self.contentStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    DOEnvironmentManager *envManager = [DOEnvironmentManager sharedManager];
    DOExploitManager *exploitManager = [DOExploitManager sharedManager];
    DOPreferenceManager *prefs = [DOPreferenceManager sharedManager];

    NSSortDescriptor *prioritySort = [NSSortDescriptor sortDescriptorWithKey:@"priority" ascending:NO];

    if (envManager.isSupported) {
        if (!envManager.isJailbroken) {
            [self addSectionTitle:DOLocalizedString(@"Section_Exploits")];
            NSMutableArray<TTSettingRow *> *rows = [NSMutableArray array];

            NSArray<DOExploit *> *kernels = [[exploitManager availableExploitsForType:EXPLOIT_TYPE_KERNEL] sortedArrayUsingDescriptors:@[prioritySort]];
            if (kernels.count > 0) {
                TTSettingRow *row = [TTSettingRow new];
                row.title = DOLocalizedString(@"Kernel Exploit");
                row.iconName = @"cpu";
                row.style = TTRowStyleValue;
                row.valueText = exploitManager.selectedKernelExploit.displayName ?: @"";
                NSMutableArray *titles = [NSMutableArray array];
                NSMutableArray *ids = [NSMutableArray array];
                for (DOExploit *exploit in kernels) {
                    NSString *title = exploit.name;
                    if ([exploit.identifier isEqualToString:kernels.firstObject.identifier]) {
                        title = [title stringByAppendingFormat:@" (%@)", DOLocalizedString(@"Recommended")];
                    }
                    [titles addObject:title];
                    [ids addObject:exploit.identifier];
                }
                row.optionTitles = titles;
                row.optionHandler = ^(NSUInteger idx) {
                    [prefs setPreferenceValue:ids[idx] forKey:@"selectedKernelExploit"];
                };
                [rows addObject:row];
            }

            if (envManager.isArm64e) {
                NSArray<DOExploit *> *pacs = [[exploitManager availableExploitsForType:EXPLOIT_TYPE_PAC] sortedArrayUsingDescriptors:@[prioritySort]];
                TTSettingRow *pacRow = [TTSettingRow new];
                pacRow.title = DOLocalizedString(@"PAC Bypass");
                pacRow.iconName = @"shield.lefthalf.filled";
                pacRow.style = TTRowStyleValue;
                NSMutableArray *pacTitles = [NSMutableArray array];
                NSMutableArray *pacIds = [NSMutableArray array];
                if (![envManager isPACBypassRequired]) {
                    [pacTitles addObject:DOLocalizedString(@"None")];
                    [pacIds addObject:@"none"];
                }
                for (DOExploit *exploit in pacs) {
                    NSString *title = exploit.name;
                    if ([exploit.identifier isEqualToString:pacs.firstObject.identifier]) {
                        title = [title stringByAppendingFormat:@" (%@)", DOLocalizedString(@"Recommended")];
                    }
                    [pacTitles addObject:title];
                    [pacIds addObject:exploit.identifier];
                }
                pacRow.optionTitles = pacTitles;
                NSString *pref = [prefs preferenceValueForKey:@"selectedPACBypass"];
                pacRow.valueText = [pref isKindOfClass:NSString.class] && [pacIds containsObject:pref] ? pref : (pacIds.firstObject ?: @"");
                // show the full title of the selected entry
                NSUInteger selIdx = [pacIds indexOfObject:pacRow.valueText];
                if (selIdx != NSNotFound) pacRow.valueText = pacTitles[selIdx];
                pacRow.optionHandler = ^(NSUInteger idx) {
                    [prefs setPreferenceValue:pacIds[idx] forKey:@"selectedPACBypass"];
                };
                [rows addObject:pacRow];

                NSArray<DOExploit *> *ppls = [[exploitManager availableExploitsForType:EXPLOIT_TYPE_PPL] sortedArrayUsingDescriptors:@[prioritySort]];
                TTSettingRow *pplRow = [TTSettingRow new];
                pplRow.title = DOLocalizedString(envManager.isSPTM ? @"SPTM Bypass" : @"PPL Bypass");
                pplRow.iconName = @"lock.shield";
                pplRow.style = TTRowStyleValue;
                NSMutableArray *pplTitles = [NSMutableArray array];
                NSMutableArray *pplIds = [NSMutableArray array];
                for (DOExploit *exploit in ppls) {
                    NSString *title = exploit.name;
                    if ([exploit.identifier isEqualToString:ppls.firstObject.identifier]) {
                        title = [title stringByAppendingFormat:@" (%@)", DOLocalizedString(@"Recommended")];
                    }
                    [pplTitles addObject:title];
                    [pplIds addObject:exploit.identifier];
                }
                pplRow.optionTitles = pplTitles;
                NSString *pplPref = [prefs preferenceValueForKey:@"selectedPPLBypass"];
                NSString *pplSel = [pplPref isKindOfClass:NSString.class] && [pplIds containsObject:pplPref] ? pplPref : (pplIds.firstObject ?: @"");
                NSUInteger pplIdx = [pplIds indexOfObject:pplSel];
                pplRow.valueText = (pplIdx != NSNotFound) ? pplTitles[pplIdx] : @"";
                pplRow.optionHandler = ^(NSUInteger idx) {
                    [prefs setPreferenceValue:pplIds[idx] forKey:@"selectedPPLBypass"];
                };
                [rows addObject:pplRow];
            }

            if (rows.count > 0) [self addCard:rows];
        }

        [self addSectionTitle:DOLocalizedString(@"Section_Jailbreak_Settings")];
        NSMutableArray<TTSettingRow *> *settingsRows = [NSMutableArray array];

        {
            TTSettingRow *row = [TTSettingRow new];
            row.title = DOLocalizedString(@"Settings_Tweak_Injection");
            row.iconName = @"wand.and.stars";
            row.style = TTRowStyleSwitch;
            row.switchOn = envManager.isJailbroken ? envManager.isTweakInjectionEnabled : [prefs boolPreferenceValueForKey:@"tweakInjectionEnabled" fallback:YES];
            __weak typeof(self) weakSelf = self;
            row.toggleHandler = ^(BOOL on) {
                [prefs setPreferenceValue:@(on) forKey:@"tweakInjectionEnabled"];
                if (envManager.isJailbroken) {
                    [envManager setTweakInjectionEnabled:on];
                    UIAlertController *alert = [UIAlertController alertControllerWithTitle:DOLocalizedString(@"Alert_Tweak_Injection_Toggled_Title") message:DOLocalizedString(@"Alert_Tweak_Injection_Toggled_Body") preferredStyle:UIAlertControllerStyleAlert];
                    [alert addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Alert_Tweak_Injection_Toggled_Reboot_Now") style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                        [envManager rebootUserspace];
                    }]];
                    [alert addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Alert_Tweak_Injection_Toggled_Reboot_Later") style:UIAlertActionStyleCancel handler:nil]];
                    [weakSelf presentViewController:alert animated:YES completion:nil];
                }
            };
            [settingsRows addObject:row];
        }

        if (!envManager.isJailbroken) {
            TTSettingRow *row = [TTSettingRow new];
            row.title = DOLocalizedString(@"Settings_Verbose_Logs");
            row.iconName = @"terminal";
            row.style = TTRowStyleSwitch;
            row.switchOn = [prefs boolPreferenceValueForKey:@"verboseLogsEnabled" fallback:NO];
            row.toggleHandler = ^(BOOL on) {
                [prefs setPreferenceValue:@(on) forKey:@"verboseLogsEnabled"];
            };
            [settingsRows addObject:row];
        }

        {
            TTSettingRow *row = [TTSettingRow new];
            row.title = DOLocalizedString(@"Settings_iDownload");
            row.iconName = @"arrow.down.app";
            row.style = TTRowStyleSwitch;
            row.switchOn = envManager.isJailbroken ? envManager.isIDownloadEnabled : [prefs boolPreferenceValueForKey:@"idownloadEnabled" fallback:NO];
            row.toggleHandler = ^(BOOL on) {
                [prefs setPreferenceValue:@(on) forKey:@"idownloadEnabled"];
                if (envManager.isJailbroken) {
                    [envManager setIDownloadLoaded:on needsUnsandbox:YES];
                }
            };
            [settingsRows addObject:row];
        }

        {
            TTSettingRow *row = [TTSettingRow new];
            row.title = DOLocalizedString(@"Settings_Apps_JIT");
            row.iconName = @"bolt.fill";
            row.style = TTRowStyleSwitch;
            row.switchOn = envManager.isJailbroken ? jbclient_jbsettings_get_bool("markAppsAsDebugged") : [prefs boolPreferenceValueForKey:@"appJITEnabled" fallback:YES];
            row.toggleHandler = ^(BOOL on) {
                [prefs setPreferenceValue:@(on) forKey:@"appJITEnabled"];
                if (envManager.isJailbroken) {
                    jbclient_platform_jbsettings_set_bool("markAppsAsDebugged", on);
                }
            };
            [settingsRows addObject:row];
        }

        {
            TTSettingRow *row = [TTSettingRow new];
            row.title = DOLocalizedString(@"Settings_Jetsam_Multiplier");
            row.iconName = @"memorychip";
            row.style = TTRowStyleValue;
            NSArray *numbers = @[@2, @3, @4, @5, @6, @7, @8];
            NSArray *titles = @[@"1x", @"1.5x", @"2x", @"2.5x", [NSString stringWithFormat:@"3x (%@)", DOLocalizedString(@"Recommended")], @"3.5x", @"4x"];
            double raw = 0;
            if (envManager.isJailbroken) {
                double v = jbclient_jbsettings_get_double("jetsamMultiplier");
                raw = (v < 1 || isnan(v)) ? 6 : ceil(v * 2);
            } else {
                NSNumber *pref = [prefs preferenceValueForKey:@"jetsamMultiplier"];
                raw = pref ? pref.doubleValue : 6;
            }
            NSUInteger idx = [numbers indexOfObject:@((NSInteger)raw)];
            row.valueText = idx != NSNotFound ? titles[idx] : titles[4];
            row.optionTitles = titles;
            row.optionHandler = ^(NSUInteger chosen) {
                NSNumber *value = numbers[chosen];
                [prefs setPreferenceValue:value forKey:@"jetsamMultiplier"];
                if (envManager.isJailbroken) {
                    jbclient_platform_jbsettings_set_double("jetsamMultiplier", value.doubleValue / 2.0);
                }
            };
            [settingsRows addObject:row];
        }

        if (!envManager.isJailbroken && !envManager.isInstalledThroughTrollStore) {
            TTSettingRow *row = [TTSettingRow new];
            row.title = DOLocalizedString(@"Button_Remove_Jailbreak");
            row.iconName = @"trash";
            row.style = TTRowStyleSwitch;
            row.destructive = YES;
            row.switchOn = [prefs boolPreferenceValueForKey:@"removeJailbreakEnabled" fallback:NO];
            __weak typeof(self) weakSelf = self;
            row.toggleHandler = ^(BOOL on) {
                [prefs setPreferenceValue:@(on) forKey:@"removeJailbreakEnabled"];
                if (on) {
                    UIAlertController *alert = [UIAlertController alertControllerWithTitle:DOLocalizedString(@"Alert_Remove_Jailbreak_Title") message:DOLocalizedString(@"Alert_Remove_Jailbreak_Enabled_Body") preferredStyle:UIAlertControllerStyleAlert];
                    [alert addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Continue") style:UIAlertActionStyleDestructive handler:nil]];
                    [alert addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Cancel") style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                        [prefs setPreferenceValue:@NO forKey:@"removeJailbreakEnabled"];
                        [weakSelf rebuildContent];
                    }]];
                    [weakSelf presentViewController:alert animated:YES completion:nil];
                }
            };
            [settingsRows addObject:row];
        }

        [self addCard:settingsRows];

        if (envManager.isBootstrapped) {
            [self addSectionTitle:DOLocalizedString(@"Section_Actions")];
            NSMutableArray<TTSettingRow *> *actions = [NSMutableArray array];

            if (envManager.isJailbroken) {
                TTSettingRow *refresh = [TTSettingRow new];
                refresh.title = DOLocalizedString(@"Button_Refresh_Jailbreak_Apps");
                refresh.iconName = @"arrow.triangle.2.circlepath";
                refresh.style = TTRowStyleButton;
                refresh.selectHandler = ^{
                    [envManager refreshJailbreakApps];
                };
                [actions addObject:refresh];

                TTSettingRow *pw = [TTSettingRow new];
                pw.title = DOLocalizedString(@"Button_Change_Mobile_Password");
                pw.iconName = @"key";
                pw.style = TTRowStyleButton;
                __weak typeof(self) weakSelf = self;
                pw.selectHandler = ^{
                    [weakSelf changeMobilePasswordWithAuthenticationPressed];
                };
                [actions addObject:pw];

                TTSettingRow *reinstall = [TTSettingRow new];
                reinstall.title = DOLocalizedString(@"Button_Reinstall_Package_Managers");
                reinstall.iconName = @"shippingbox.and.arrow.backward";
                reinstall.style = TTRowStyleButton;
                __weak typeof(self) weakSelf2 = self;
                reinstall.selectHandler = ^{
                    [weakSelf2.navigationController pushViewController:[[DOPkgManagerPickerViewController alloc] init] animated:YES];
                };
                [actions addObject:reinstall];
            }

            BOOL hideShown = (envManager.isJailbroken || (envManager.isInstalledThroughTrollStore && !envManager.isJailbreakHidden));
            if (hideShown) {
                TTSettingRow *hide = [TTSettingRow new];
                hide.title = DOLocalizedString(envManager.isJailbreakHidden ? @"Button_Unhide_Jailbreak" : @"Button_Hide_Jailbreak");
                hide.iconName = envManager.isJailbreakHidden ? @"eye" : @"eye.slash";
                hide.style = TTRowStyleButton;
                __weak typeof(self) weakSelf = self;
                hide.selectHandler = ^{
                    [envManager setJailbreakHidden:!envManager.isJailbreakHidden];
                    [weakSelf rebuildContent];
                };
                [actions addObject:hide];
            }

            if (!envManager.isJailbroken && envManager.isInstalledThroughTrollStore) {
                TTSettingRow *remove = [TTSettingRow new];
                remove.title = DOLocalizedString(@"Button_Remove_Jailbreak");
                remove.iconName = @"trash";
                remove.style = TTRowStyleButton;
                remove.destructive = YES;
                __weak typeof(self) weakSelf = self;
                remove.selectHandler = ^{
                    [weakSelf removeJailbreakPressed];
                };
                [actions addObject:remove];
            }

            if (actions.count > 0) {
                [self addCard:actions];
                if (hideShown) {
                    [self addFooter:DOLocalizedString(envManager.isJailbroken ? @"Hint_Hide_Jailbreak_Jailbroken" : @"Hint_Hide_Jailbreak")];
                }
            }
        }
    }

    // Customization
    [self addSectionTitle:DOLocalizedString(@"Section_Customization")];
    {
        NSMutableArray<TTSettingRow *> *rows = [NSMutableArray array];
        TTSettingRow *themeRow = [TTSettingRow new];
        themeRow.title = DOLocalizedString(@"Theme");
        themeRow.iconName = @"paintpalette";
        themeRow.style = TTRowStyleValue;
        NSArray *themeNames = [[DOThemeManager sharedInstance] getAvailableThemeNames];
        themeRow.optionTitles = themeNames;
        themeRow.valueText = [[DOThemeManager sharedInstance] enabledTheme].name ?: @"";
        __weak typeof(self) weakSelf = self;
        themeRow.optionHandler = ^(NSUInteger idx) {
            NSArray *keys = [[DOThemeManager sharedInstance] getAvailableThemeKeys];
            if (idx < keys.count) {
                [prefs setPreferenceValue:keys[idx] forKey:@"theme"];
            }
            [weakSelf applyThemeChangeIfNeeded];
        };
        [rows addObject:themeRow];
        [self addCard:rows];
    }

    // Boot logo
    [self addSectionTitle:DOLocalizedString(@"Section_Boot_Logo")];
    {
        NSMutableArray<TTSettingRow *> *rows = [NSMutableArray array];

        BOOL bootlogoEnabled = [prefs boolPreferenceValueForKey:@"bootlogoEnabled" fallback:YES];
        TTSettingRow *bootRow = [TTSettingRow new];
        bootRow.title = DOLocalizedString(@"Enabled");
        bootRow.iconName = @"photo.on.rectangle";
        bootRow.style = TTRowStyleSwitch;
        bootRow.switchOn = bootlogoEnabled;
        __weak typeof(self) weakSelf = self;
        bootRow.toggleHandler = ^(BOOL on) {
            [prefs setPreferenceValue:@(on) forKey:@"bootlogoEnabled"];
            if (envManager.isJailbroken) {
                dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
                    [envManager updateBootLogo];
                });
            }
            [weakSelf rebuildContent];
        };
        [rows addObject:bootRow];

        if (bootlogoEnabled) {
            BOOL customEnabled = [prefs boolPreferenceValueForKey:@"customBootlogoEnabled" fallback:NO];
            TTSettingRow *customRow = [TTSettingRow new];
            customRow.title = DOLocalizedString(@"Custom_Boot_Logo");
            customRow.iconName = @"photo";
            customRow.style = TTRowStyleSwitch;
            customRow.switchOn = customEnabled;
            __weak typeof(self) weakSelf = self;
            customRow.toggleHandler = ^(BOOL on) {
                [prefs setPreferenceValue:@(on) forKey:@"customBootlogoEnabled"];
                if (envManager.isJailbroken) {
                    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
                        [envManager updateBootLogo];
                    });
                }
                [weakSelf rebuildContent];
            };
            [rows addObject:customRow];

            if (customEnabled) {
                TTSettingRow *pick = [TTSettingRow new];
                pick.title = DOLocalizedString(@"Select_Image");
                pick.iconName = @"photo.badge.plus";
                pick.style = TTRowStyleButton;
                __weak typeof(self) weakSelf = self;
                pick.selectHandler = ^{
                    [weakSelf selectCustomBootlogoPressed];
                };
                [rows addObject:pick];
            }
        }
        [self addCard:rows];
    }

    // About / source / reset
    {
        NSMutableArray<TTSettingRow *> *rows = [NSMutableArray array];
        TTSettingRow *source = [TTSettingRow new];
        source.title = DOLocalizedString(@"Credits_Button_Source_Code");
        source.iconName = @"chevron.left.forwardslash.chevron.right";
        source.style = TTRowStyleButton;
        source.selectHandler = ^{
            [[UIApplication sharedApplication] openURL:[NSURL URLWithString:@"https://github.com/emirex564-cyber/TrollTerminus"] options:@{} completionHandler:nil];
        };
        [rows addObject:source];

        TTSettingRow *reset = [TTSettingRow new];
        reset.title = DOLocalizedString(@"Reset_Settings");
        reset.iconName = @"arrow.counterclockwise";
        reset.style = TTRowStyleButton;
        reset.destructive = YES;
        __weak typeof(self) weakSelf = self;
        reset.selectHandler = ^{
            [[DOUIManager sharedInstance] resetSettings];
            [weakSelf rebuildContent];
        };
        [rows addObject:reset];
        [self addCard:rows];
    }

    [self addFooter:[NSString stringWithFormat:@"TrollTerminus %@ • TrollStore Lite\n/var/jb/Applications", [envManager appVersionDisplayString] ?: @"1.0"]];
}

#pragma mark - Actions

- (void)refreshJailbreakAppsPressed
{
    [[DOEnvironmentManager sharedManager] refreshJailbreakApps];
}

- (void)reinstallPackageManagersPressed
{
    [self.navigationController pushViewController:[[DOPkgManagerPickerViewController alloc] init] animated:YES];
}

- (void)changeMobilePasswordWithAuthenticationPressed
{
    LAContext *context = [[LAContext alloc] init];
    NSError *authError = nil;
    NSString *reason = DOLocalizedString(@"Password_Auth_Required");

    if ([context canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&authError]) {
        [context evaluatePolicy:LAPolicyDeviceOwnerAuthentication
                localizedReason:reason
                          reply:^(BOOL success, NSError * _Nullable error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (success) {
                    [self changeMobilePassword];
                }
            });
        }];
    }
    else {
        [self changeMobilePassword];
    }
}

- (void)changeMobilePassword
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:DOLocalizedString(@"Button_Change_Mobile_Password") message:DOLocalizedString(@"Alert_Change_Mobile_Password_Body") preferredStyle:UIAlertControllerStyleAlert];

    [alert addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull textField) {
        textField.placeholder = DOLocalizedString(@"Password_Placeholder");
        textField.secureTextEntry = YES;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull textField) {
        textField.placeholder = DOLocalizedString(@"Repeat_Password_Placeholder");
        textField.secureTextEntry = YES;
    }];

    [alert addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Change") style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        NSString *password = alert.textFields[0].text;
        NSString *repeatPassword = alert.textFields[1].text;
        if (![password isEqualToString:repeatPassword]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self changeMobilePassword];
            });
        }
        else {
            [[DOEnvironmentManager sharedManager] changeMobilePassword:password];
        }
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Cancel") style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)removeJailbreakPressed
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:DOLocalizedString(@"Alert_Remove_Jailbreak_Title") message:DOLocalizedString(@"Alert_Remove_Jailbreak_Pressed_Body") preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Continue") style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        DOEnvironmentManager *envManager = [DOEnvironmentManager sharedManager];
        [envManager deleteBootstrap];
        if (envManager.isJailbroken) {
            [envManager reboot];
        }
        else {
            if (gSystemInfo.jailbreakInfo.rootPath) {
                free(gSystemInfo.jailbreakInfo.rootPath);
                gSystemInfo.jailbreakInfo.rootPath = NULL;
                [envManager locateJailbreakRoot];
            }
            [self rebuildContent];
        }
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:DOLocalizedString(@"Button_Cancel") style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)selectCustomBootlogoPressed
{
    PHAuthorizationStatus status = [PHPhotoLibrary authorizationStatus];
    if (status == PHAuthorizationStatusDenied || status == PHAuthorizationStatusRestricted) {
        return;
    }
    else if (status == PHAuthorizationStatusNotDetermined) {
        [PHPhotoLibrary requestAuthorization:^(PHAuthorizationStatus status) {
            if (status == PHAuthorizationStatusAuthorized) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [self selectCustomBootlogoPressed];
                });
            }
        }];
        return;
    }

    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.delegate = self;
    picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    [self presentViewController:picker animated:YES completion:nil];
}

#pragma mark - Boot Logo Picker

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<NSString *,id> *)info
{
    UIImage *chosenImage = info[UIImagePickerControllerEditedImage];
    if (!chosenImage) {
        chosenImage = info[UIImagePickerControllerOriginalImage];
    }

    UIGraphicsBeginImageContextWithOptions(chosenImage.size, NO, 1.0);
    [chosenImage drawInRect:CGRectMake(0, 0, chosenImage.size.width, chosenImage.size.height)];
    chosenImage = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();

    [UIImagePNGRepresentation(chosenImage) writeToFile:[DOUIManager sharedInstance].bootlogoPath atomically:YES];

    if ([DOEnvironmentManager sharedManager].isJailbroken) {
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            [[DOEnvironmentManager sharedManager] updateBootLogo];
        });
    }

    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker
{
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

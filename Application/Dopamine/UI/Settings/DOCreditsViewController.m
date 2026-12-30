//
//  DOCreditsViewController.m
//  TrollTerminus
//

#import "DOCreditsViewController.h"
#import "DOLicenseViewController.h"
#import "DOUIManager.h"
#import "DOEnvironmentManager.h"
#import "DOGlobalAppearance.h"
#import <objc/runtime.h>

static NSString *const kTrollTerminusSourceURL = @"https://github.com/emirex564-cyber/TrollTerminus";

@interface DOCreditsViewController ()
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;
@end

@implementation DOCreditsViewController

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
    title.text = DOLocalizedString(@"Menu_Credits_Title");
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
    self.contentStack.spacing = 10;
    self.contentStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.contentStack];

    [NSLayoutConstraint activateConstraints:@[
        [self.contentStack.topAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.topAnchor constant:14],
        [self.contentStack.bottomAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.bottomAnchor constant:-24],
        [self.contentStack.leadingAnchor constraintEqualToAnchor:self.scrollView.frameLayoutGuide.leadingAnchor constant:16],
        [self.contentStack.trailingAnchor constraintEqualToAnchor:self.scrollView.frameLayoutGuide.trailingAnchor constant:-16],
    ]];

    UILabel *bigTitle = [[UILabel alloc] init];
    bigTitle.text = @"TrollTerminus";
    bigTitle.font = [UIFont systemFontOfSize:28 weight:UIFontWeightHeavy];
    bigTitle.textColor = [UIColor whiteColor];
    bigTitle.textAlignment = NSTextAlignmentCenter;
    [self.contentStack addArrangedSubview:bigTitle];

    UILabel *subTitle = [[UILabel alloc] init];
    subTitle.text = [NSString stringWithFormat:@"%@ • %@", DOLocalizedString(@"TT_Subtitle"), [DOEnvironmentManager sharedManager].appVersionDisplayString ?: @"1.0"];
    subTitle.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    subTitle.textColor = [[DOGlobalAppearance accentColor] colorWithAlphaComponent:0.9];
    subTitle.textAlignment = NSTextAlignmentCenter;
    [self.contentStack addArrangedSubview:subTitle];

    UILabel *blurb = [[UILabel alloc] init];
    blurb.text = DOLocalizedString(@"TT_Credits_Blurb");
    blurb.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    blurb.textColor = [UIColor colorWithWhite:1.0 alpha:0.6];
    blurb.numberOfLines = 0;
    blurb.textAlignment = NSTextAlignmentCenter;
    [self.contentStack addArrangedSubview:blurb];
    [self.contentStack setCustomSpacing:16 afterView:blurb];

    NSArray *credits = @[
        @[@"opa334", @"Dopamine / TrollStore / opainject", @"https://github.com/opa334"],
        @[@"xz4dra", @"Zenmine", @"https://github.com/xz4dra/zenmine"],
        @[@"EliasGabr", @"Dopamine-iPhone11", @"https://github.com/EliasGabr/Dopamine-iPhone11"],
        @[@"Évelyne", @"ElleKit", @"https://github.com/evelyneee"],
        @[@"Terminus + momentarius", @"iOS 27 kernel r/w & PPL bypass", @"https://github.com/emirex564-cyber/TrollTerminus"],
        @[@"Procursus", @"Bootstrap", @"https://github.com/ProcursusTeam"],
    ];

    UIStackView *card = [[UIStackView alloc] init];
    card.axis = UILayoutConstraintAxisVertical;
    card.spacing = 0;
    card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.065];
    card.layer.cornerRadius = 16.0;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.masksToBounds = YES;

    for (NSUInteger i = 0; i < credits.count; i++) {
        NSArray *entry = credits[i];
        UIButton *row = [UIButton buttonWithType:UIButtonTypeCustom];
        row.translatesAutoresizingMaskIntoConstraints = NO;
        row.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        row.contentEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 14);
        [row setTitle:entry[0] forState:UIControlStateNormal];
        [row setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        row.titleLabel.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightSemibold];
        row.accessibilityHint = entry[1];
        objc_setAssociatedObject(row, "url", entry[2], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [row addTarget:self action:@selector(creditTapped:) forControlEvents:UIControlEventTouchUpInside];
        [card addArrangedSubview:row];
        [row.heightAnchor constraintEqualToConstant:46].active = YES;

        UILabel *desc = [[UILabel alloc] init];
        desc.text = [@"  " stringByAppendingString:entry[1]];
        desc.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightRegular];
        desc.textColor = [UIColor colorWithWhite:1.0 alpha:0.45];
        [card addArrangedSubview:desc];

        if (i + 1 < credits.count) {
            UIView *sep = [[UIView alloc] init];
            sep.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
            [sep.heightAnchor constraintEqualToConstant:1].active = YES;
            [card addArrangedSubview:sep];
        }
    }
    [self.contentStack addArrangedSubview:card];
    [self.contentStack setCustomSpacing:16 afterView:card];

    NSArray *buttons = @[
        @[DOLocalizedString(@"Credits_Button_Source_Code"), @"chevron.left.forwardslash.chevron.right", @"source"],
        @[DOLocalizedString(@"Credits_Button_Discord"), @"bubble.left.and.bubble.right.fill", @"discord"],
        @[DOLocalizedString(@"Credits_Button_License"), @"doc.text", @"license"],
    ];
    UIStackView *btnCard = [[UIStackView alloc] init];
    btnCard.axis = UILayoutConstraintAxisVertical;
    btnCard.spacing = 0;
    btnCard.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.065];
    btnCard.layer.cornerRadius = 16.0;
    btnCard.layer.cornerCurve = kCACornerCurveContinuous;
    btnCard.layer.masksToBounds = YES;
    for (NSUInteger i = 0; i < buttons.count; i++) {
        NSArray *b = buttons[i];
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.translatesAutoresizingMaskIntoConstraints = NO;
        btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        btn.contentEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 14);
        [btn setTitle:b[0] forState:UIControlStateNormal];
        [btn setTitleColor:[DOGlobalAppearance accentColor] forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        [btn setImage:[UIImage systemImageNamed:b[1]] forState:UIControlStateNormal];
        btn.tintColor = [DOGlobalAppearance accentColor];
        btn.imageEdgeInsets = UIEdgeInsetsMake(0, 0, 0, 10);
        btn.tag = i;
        [btn addTarget:self action:@selector(buttonTapped:) forControlEvents:UIControlEventTouchUpInside];
        [btnCard addArrangedSubview:btn];
        [btn.heightAnchor constraintEqualToConstant:48].active = YES;
        if (i + 1 < buttons.count) {
            UIView *sep = [[UIView alloc] init];
            sep.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
            [sep.heightAnchor constraintEqualToConstant:1].active = YES;
            [btnCard addArrangedSubview:sep];
        }
    }
    [self.contentStack addArrangedSubview:btnCard];
}

- (void)creditTapped:(UIButton *)sender
{
    NSString *url = objc_getAssociatedObject(sender, "url");
    if (url) [[UIApplication sharedApplication] openURL:[NSURL URLWithString:url] options:@{} completionHandler:nil];
}

- (void)buttonTapped:(UIButton *)sender
{
    if (sender.tag == 0) {
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:kTrollTerminusSourceURL] options:@{} completionHandler:nil];
    }
    else if (sender.tag == 1) {
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:@"https://discord.gg/jb"] options:@{} completionHandler:nil];
    }
    else {
        [self.navigationController pushViewController:[[DOLicenseViewController alloc] init] animated:YES];
    }
}

- (void)dismiss
{
    [self.navigationController popViewControllerAnimated:YES];
}

@end

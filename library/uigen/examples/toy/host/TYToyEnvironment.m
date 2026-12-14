#import "TYToyEnvironment.h"

#define TYToyUnsupported() [NSException raise:NSInternalInconsistencyException format:@"the toy's environment does not support %@", NSStringFromSelector(_cmd)]

static const NSInteger TYToyActionButtonTag = 0x7460;

@implementation TYToyEnvironment

- (instancetype)init {
    self = [super init];
    if (!self)
        return nil;
    _alerts = [NSMutableArray array];
    _toasts = [NSMutableArray array];
    return self;
}

- (UIColor *)listBackgroundColour { return [UIColor whiteColor]; }
- (UIColor *)separatorColour { return [UIColor lightGrayColor]; }
- (UIColor *)groupedSeparatorColour { return [UIColor lightGrayColor]; }
- (UIColor *)primaryTextColour { return [UIColor blackColor]; }
- (UIColor *)secondaryTextColour { return [UIColor darkGrayColor]; }
- (UIColor *)cellDetailColour { return [UIColor grayColor]; }
- (UIColor *)accentColour { return [UIColor blueColor]; }
- (UIColor *)groupedActionColour { return [UIColor blueColor]; }
- (UIColor *)groupedInfoColour { return [UIColor grayColor]; }
- (UIColor *)groupedDestructiveColour { return [UIColor redColor]; }
- (UIColor *)groupedDisabledColour { return [UIColor lightGrayColor]; }
- (UIColor *)groupedTitleColour { return [UIColor blackColor]; }
- (UIColor *)groupedListBackground { return [UIColor colorWithWhite:0.95 alpha:1]; }
- (NSTextAlignment)leadingTextAlignment { return NSTextAlignmentLeft; }
- (CGFloat)actionRowHeight { return 44; }
- (CGFloat)avatarRowHeight { return 44; }
- (CGFloat)avatarCornerRadius { return 22; }

- (void)styleCell:(UITableViewCell *)cell {
}

- (void)styleNavigationBar:(UINavigationBar *)bar {
}

- (void)styleScopeButton:(UIButton *)button selected:(BOOL)selected {
}

- (UIView *)groupedHeaderViewWithTitle:(NSString *)title width:(CGFloat)width {
    return [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 30)];
}

- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width {
    return [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 0)];
}

- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width positive:(BOOL)positive {
    return [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 0)];
}

- (CGFloat)groupedCommentHeightForText:(NSString *)text width:(CGFloat)width {
    return 0;
}

- (void)setGroupedCommentText:(NSString *)text positive:(BOOL)positive inView:(UIView *)view {
}

- (UIBarButtonItem *)headerBarButtonItemWithTitle:(NSString *)title bold:(BOOL)bold target:(id)target action:(SEL)action {
    return [[UIBarButtonItem alloc] initWithTitle:title style:UIBarButtonItemStylePlain target:target action:action];
}

- (UIButton *)actionButtonWithTitle:(NSString *)title kind:(TYTableButtonKind)kind target:(id)target action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (UIButton *)actionButtonInCell:(UITableViewCell *)cell title:(NSString *)title kind:(TYTableButtonKind)kind target:(id)target action:(SEL)action {
    UIButton *button = [self actionButtonWithTitle:title kind:kind target:target action:action];
    button.tag = TYToyActionButtonTag;
    button.frame = cell.contentView.bounds;
    [cell.contentView addSubview:button];
    return button;
}

- (void)setActionButton:(UIButton *)button enabled:(BOOL)enabled {
    button.enabled = enabled;
}

- (void)removeActionButtonFromCell:(UITableViewCell *)cell {
    for (UIView *view in cell.contentView.subviews) {
        if (view.tag == TYToyActionButtonTag)
            [view removeFromSuperview];
    }
}

- (NSString *)localizedDone { return @"Done"; }
- (NSString *)localizedEdit { return @"Edit"; }
- (NSString *)localizedCancel { return @"Cancel"; }
- (NSString *)localizedClose { return @"Close"; }
- (NSString *)localizedJustNow { return @"just now"; }
- (NSString *)localizedMinutesAgo:(NSInteger)minutes { return [NSString stringWithFormat:@"%ld min ago", (long)minutes]; }
- (NSString *)localizedHoursAgo:(NSInteger)hours { return [NSString stringWithFormat:@"%ld h ago", (long)hours]; }

- (void)presentErrorText:(NSString *)text {
    [self.alerts addObject:text];
}

- (void)presentAlertTitle:(NSString *)title text:(NSString *)text {
    [self presentAlertText:text];
}

- (void)presentAlertText:(NSString *)text {
    [self.alerts addObject:text];
}

- (void)presentToastText:(NSString *)text inView:(UIView *)view {
    [self.toasts addObject:text];
}

- (void)presentConfirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform {
    TYToyUnsupported();
}

- (void)presentPromptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(TYTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform {
    TYToyUnsupported();
}

- (id)presentChoiceWithTitle:(NSString *)title titles:(NSArray *)titles target:(id)target fromRect:(CGRect)rect inView:(UIView *)view selected:(void (^)(NSInteger index))selected {
    TYToyUnsupported();
    return nil;
}

- (id<TYTableAvatarSource>)newAvatarSource {
    return nil;
}

- (BOOL)isImageSourceAvailable:(TYAvatarImageSource)source {
    return NO;
}

- (void)presentImagePickerForSource:(TYAvatarImageSource)source anchorRect:(CGRect)anchorRect inView:(UIView *)view completion:(void (^)(UIImage *image))completion {
    TYToyUnsupported();
}

- (UILabel *)headerNameLabelWithFrame:(CGRect)frame {
    return [[UILabel alloc] initWithFrame:frame];
}

- (UILabel *)headerStatusLabelWithFrame:(CGRect)frame {
    return [[UILabel alloc] initWithFrame:frame];
}

- (void)applyStatusDate:(long long)date toLabel:(UILabel *)label {
    TYToyUnsupported();
}

- (UIView *)unreadBadgeWithCount:(NSInteger)count {
    TYToyUnsupported();
    return nil;
}

- (UIView *)richFooterViewWithText:(NSAttributedString *)text width:(CGFloat)width link:(void (^)(NSDictionary *link))link {
    TYToyUnsupported();
    return nil;
}

- (CGFloat)richFooterHeightForText:(NSAttributedString *)text width:(CGFloat)width {
    TYToyUnsupported();
    return 0;
}

@end

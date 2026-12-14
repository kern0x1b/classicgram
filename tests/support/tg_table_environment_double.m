#import "tg_table_environment_double.h"
#import "TGStrings.h"

@implementation TGTableEnvironmentDouble

- (UIColor *)listBackgroundColour {
	return [UIColor whiteColor];
}

- (UIColor *)separatorColour {
	return [UIColor grayColor];
}

- (UIColor *)groupedSeparatorColour {
	return [UIColor grayColor];
}

- (UIColor *)primaryTextColour {
	return [UIColor blackColor];
}

- (UIColor *)secondaryTextColour {
	return [UIColor darkGrayColor];
}

- (UIColor *)cellDetailColour {
	return [UIColor darkGrayColor];
}

- (UIColor *)accentColour {
	return [UIColor blueColor];
}

- (UIColor *)groupedActionColour {
	return [UIColor blueColor];
}

- (UIColor *)groupedInfoColour {
	return [UIColor darkGrayColor];
}

- (UIColor *)groupedDestructiveColour {
	return [UIColor redColor];
}

- (UIColor *)groupedDisabledColour {
	return [UIColor lightGrayColor];
}

- (UIColor *)groupedTitleColour {
	return [UIColor blackColor];
}

- (UIColor *)groupedListBackground {
	return [UIColor whiteColor];
}

- (NSTextAlignment)leadingTextAlignment {
	return NSTextAlignmentLeft;
}

- (CGFloat)actionRowHeight {
	return 44;
}

- (void)styleCell:(UITableViewCell *)cell {
}

- (void)styleNavigationBar:(UINavigationBar *)bar {
}

- (void)styleScopeButton:(UIButton *)button selected:(BOOL)selected {
}

- (UIView *)groupedHeaderViewWithTitle:(NSString *)title width:(CGFloat)width {
	return nil;
}

- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width {
	return nil;
}

- (UIColor *)tableColourForRole:(TGTableColourRole)role style:(TGTableStyle)style {
	return [UIColor whiteColor];
}

- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width tone:(TGTableFooterTone)tone {
	return nil;
}

- (CGFloat)groupedCommentHeightForText:(NSString *)text width:(CGFloat)width {
	return 0;
}

- (void)setGroupedCommentText:(NSString *)text tone:(TGTableFooterTone)tone inView:(UIView *)view {
}

- (UIBarButtonItem *)headerBarButtonItemWithTitle:(NSString *)title bold:(BOOL)bold target:(id)target action:(SEL)action {
	return nil;
}

- (UIButton *)actionButtonWithTitle:(NSString *)title kind:(TGTableButtonKind)kind target:(id)target action:(SEL)action {
	return nil;
}

- (UIButton *)actionButtonInCell:(UITableViewCell *)cell title:(NSString *)title kind:(TGTableButtonKind)kind target:(id)target action:(SEL)action {
	return nil;
}

- (void)setActionButton:(UIButton *)button enabled:(BOOL)enabled {
}

- (void)removeActionButtonFromCell:(UITableViewCell *)cell {
}

- (NSString *)localizedDone {
	return TGStr_Common_Done();
}

- (NSString *)localizedEdit {
	return TGStr_Common_Edit();
}

- (NSString *)localizedCancel {
	return TGStr_Common_Cancel();
}

- (NSString *)localizedClose {
	return TGStr_Common_Close();
}

- (NSString *)localizedRetry {
	return TGStr_Common_Retry();
}

- (NSString *)localizedJustNow {
	return TGStr_Time_JustNow();
}

- (NSString *)localizedMinutesAgo:(NSInteger)minutes {
	return TGStr_Time_MinutesAgo(minutes);
}

- (NSString *)localizedHoursAgo:(NSInteger)hours {
	return TGStr_Time_HoursAgo(hours);
}

- (void)presentErrorText:(NSString *)text {
}

- (void)presentConfirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform {
}

- (void)presentPromptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(TGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform {
}

- (id)presentChoiceWithTitle:(NSString *)title titles:(NSArray *)titles target:(id)target fromRect:(CGRect)rect inView:(UIView *)view selected:(void (^)(NSInteger index))selected {
	return nil;
}

- (UILabel *)headerNameLabelWithFrame:(CGRect)frame {
	return [[UILabel alloc] initWithFrame:frame];
}

- (UILabel *)headerStatusLabelWithFrame:(CGRect)frame {
	return [[UILabel alloc] initWithFrame:frame];
}

- (void)applyStatusDate:(long long)date toLabel:(UILabel *)label {
}

- (UIView *)unreadBadgeWithCount:(NSInteger)count {
	return nil;
}

- (UIView *)failureViewWithText:(NSString *)text retry:(dispatch_block_t)retry {
	return nil;
}

- (UIView *)richFooterViewWithText:(NSAttributedString *)text width:(CGFloat)width link:(void (^)(NSDictionary *link))link {
	return nil;
}

- (CGFloat)richFooterHeightForText:(NSAttributedString *)text width:(CGFloat)width {
	return 0;
}

@end

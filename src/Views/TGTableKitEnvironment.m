#import "TGTableKitEnvironment.h"
#import "TGEmojiLabel.h"
#import "TGEmptyStateView.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGComplaintAlert.h"
#import "TGContactName.h"
#import "TGContactRowMetrics.h"
#import "TGGroupedCaption.h"
#import "TGIcons.h"
#import "TGListBackground.h"
#import "TGLocalization.h"
#import "TGLocalizedLayout.h"
#import "TGStrings.h"
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGProfileStyle.h"
#import "TGTableRichFooterView.h"
#import "TGTableUnreadBadge.h"
#import "TGTheme.h"
#import "UIButton+TGScopeButtonStyle.h"

#pragma clang diagnostic error "-Wprotocol"

static TGActionButtonKind TGActionButtonKindForTable(TGTableButtonKind kind) {
	return kind == TGTableButtonKindDestructive ? TGActionButtonKindDestructive
		: kind == TGTableButtonKindPositive ? TGActionButtonKindPositive : TGActionButtonKindNeutral;
}

@implementation TGTableKitEnvironment

- (UIColor *)tableColourForRole:(TGTableColourRole)role style:(TGTableStyle)style {
	switch (role) {
		case TGTableColourRoleBackground:
			return style == TGTableStylePlain ? [self listBackgroundColour] : [self groupedListBackground];
		case TGTableColourRoleSeparator:
			return [self separatorColour];
		case TGTableColourRoleGroupedSeparator:
			return [self groupedSeparatorColour];
	}
}

- (UIColor *)listBackgroundColour {
	return [[TGTheme shared] listBackgroundColour];
}

- (UIColor *)separatorColour {
	return [[TGTheme shared] separatorColour];
}

- (UIColor *)groupedSeparatorColour {
	return [[TGTheme shared] groupedSeparatorColour];
}

- (UIColor *)primaryTextColour {
	return [[TGTheme shared] primaryTextColour];
}

- (UIColor *)secondaryTextColour {
	return [[TGTheme shared] secondaryTextColour];
}

- (UIColor *)cellDetailColour {
	return [[TGTheme shared] cellDetailColour];
}

- (UIColor *)accentColour {
	return [[TGTheme shared] accentColour];
}

- (UIColor *)groupedActionColour {
	return [[TGTheme shared] groupedActionColour];
}

- (UIColor *)groupedInfoColour {
	return [[TGTheme shared] groupedInfoColour];
}

- (UIColor *)groupedDestructiveColour {
	return [[TGTheme shared] groupedDestructiveColour];
}

- (UIColor *)groupedDisabledColour {
	return [[TGTheme shared] groupedDisabledColour];
}

- (UIColor *)groupedTitleColour {
	return [[TGTheme shared] groupedTitleColour];
}

- (UIColor *)groupedListBackground {
	return TGGroupedListBackground();
}

- (NSTextAlignment)leadingTextAlignment {
	return TGLocalizedLeadingTextAlignment();
}

- (CGFloat)actionRowHeight {
	return TGActionRowHeight();
}

- (void)styleCell:(UITableViewCell *)cell {
	[[TGTheme shared] styleCell:cell];
}

- (void)styleNavigationBar:(UINavigationBar *)bar {
	[[TGTheme shared] styleNavigationBar:bar];
}

- (void)styleScopeButton:(UIButton *)button selected:(BOOL)selected {
	[button tg_styleAsScopeButtonSelected:selected];
}

- (UIView *)groupedHeaderViewWithTitle:(NSString *)title width:(CGFloat)width {
	return [[TGTheme shared] groupedHeaderViewWithTitle:title width:width];
}

- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width {
	return [[TGTheme shared] groupedCommentViewWithText:text width:width];
}

- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width tone:(TGTableFooterTone)tone {
	return [[TGTheme shared] groupedCommentViewWithText:text width:width tone:tone];
}

- (CGFloat)groupedCommentHeightForText:(NSString *)text width:(CGFloat)width {
	return [[TGTheme shared] groupedCommentHeightForText:text width:width];
}

- (void)setGroupedCommentText:(NSString *)text tone:(TGTableFooterTone)tone inView:(UIView *)view {
	[[TGTheme shared] setGroupedCommentText:text tone:tone inView:view];
}

- (UIBarButtonItem *)headerBarButtonItemWithTitle:(NSString *)title bold:(BOOL)bold target:(id)target action:(SEL)action {
	return [TGIcons headerBarButtonItemWithTitle:title bold:bold target:target action:action];
}

- (UIButton *)actionButtonWithTitle:(NSString *)title kind:(TGTableButtonKind)kind target:(id)target action:(SEL)action {
	return [TGIcons actionButtonWithTitle:title kind:TGActionButtonKindForTable(kind) target:target action:action];
}

- (UIButton *)actionButtonInCell:(UITableViewCell *)cell title:(NSString *)title kind:(TGTableButtonKind)kind target:(id)target action:(SEL)action {
	return [TGIcons actionButtonInCell:cell title:title kind:TGActionButtonKindForTable(kind) target:target action:action];
}

- (void)setActionButton:(UIButton *)button enabled:(BOOL)enabled {
	[TGIcons setActionButton:button enabled:enabled];
}

- (void)removeActionButtonFromCell:(UITableViewCell *)cell {
	[TGIcons removeActionButtonFromCell:cell];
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
	TGPrivacyComplain(text);
}

- (void)presentAlertTitle:(NSString *)title text:(NSString *)text {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:text delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil];
	[alert show];
}

- (void)presentAlertText:(NSString *)text {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:nil message:text delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil];
	[alert show];
}

- (void)presentToastText:(NSString *)text inView:(UIView *)view {
	(void)view;
	[TGAlertView presentErrorWithTitle:TGStr_Error_CouldNotCompleteAction() message:text];
}

- (void)presentConfirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button fromRect:(CGRect)rect inView:(UIView *)view perform:(void (^)(void))perform {
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:message.length ? message : title
		actions:@[ [[TGActionSheetAction alloc] initWithTitle:button action:@"perform" type:TGActionSheetActionTypeDestructive] ]
		actionBlock:^(__unused id target, NSString *action) {
			if ([action isEqualToString:@"perform"])
				perform();
		}
		target:self];
	[sheet tg_showFromRect:rect inView:view];
}

- (void)presentPromptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(TGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform {
	__weak TGAlertView *weakAlert = nil;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message cancelButtonTitle:TGStr_Common_Cancel() okButtonTitle:button completionBlock:^(bool okButtonPressed) {
		if (okButtonPressed)
			perform([weakAlert textFieldAtIndex:0].text);
	}];
	weakAlert = alert;
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	UITextField *field = [alert textFieldAtIndex:0];
	field.placeholder = placeholder;
	field.keyboardType = keyboard == TGTableKeyboardNumber ? UIKeyboardTypeNumberPad : UIKeyboardTypeDefault;
	field.text = initial;
	[alert show];
}

- (id)presentChoiceWithTitle:(NSString *)title titles:(NSArray *)titles target:(id)target fromRect:(CGRect)rect inView:(UIView *)view selected:(void (^)(NSInteger index))selected {
	NSMutableArray *actions = [NSMutableArray array];
	for (NSUInteger index = 0; index < titles.count; index++)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:titles[index]
															   action:[NSString stringWithFormat:@"%lu", (unsigned long)index]]];
	[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel()
														   action:@"cancel"
															 type:TGActionSheetActionTypeCancel]];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:title
														actions:actions
													actionBlock:^(__unused id actionTarget, NSString *action) {
		selected([action isEqualToString:@"cancel"] ? -1 : [action integerValue]);
	}
														 target:target];
	[sheet tg_showFromRect:rect inView:view];
	return sheet;
}

- (UILabel *)headerNameLabelWithFrame:(CGRect)frame {
	return [[TGEmojiLabel alloc] initWithFrame:frame];
}

- (UILabel *)headerStatusLabelWithFrame:(CGRect)frame {
	TGDateLabel *label = [[TGDateLabel alloc] initWithFrame:frame];
	label.dateFont = [UIFont systemFontOfSize:14];
	label.dateTextFont = label.dateFont;
	label.dateLabelFont = [UIFont systemFontOfSize:12];
	label.amWidth = 20;
	label.pmWidth = 20;
	label.dstOffset = 2 + TGProfileRetinaPixel();
	return label;
}

- (void)applyStatusDate:(long long)date toLabel:(UILabel *)label {
	label.text = TGProfileLastSeenText(date);
}

- (UIView *)unreadBadgeWithCount:(NSInteger)count {
	return TGTableUnreadBadge(count);
}

- (UIView *)failureViewWithText:(NSString *)text retry:(dispatch_block_t)retry {
	TGEmptyStateView *view = [[TGEmptyStateView alloc] initWithFrame:CGRectZero];
	view.bodyLabel.text = text;
	[view setActionTitle:TGStr_Common_Retry() handler:retry];
	return view;
}

- (UIView *)richFooterViewWithText:(NSAttributedString *)text width:(CGFloat)width link:(void (^)(NSDictionary *link))link {
	return [TGTableRichFooterView viewWithText:text width:width link:link];
}

- (CGFloat)richFooterHeightForText:(NSAttributedString *)text width:(CGFloat)width {
	return TGTableRichFooterHeight(text, width);
}

@end

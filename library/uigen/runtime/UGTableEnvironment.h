#import <UIKit/UIKit.h>
#import "UGTableScreen.h"

typedef NS_ENUM(NSInteger, UGTableButtonKind) {
	UGTableButtonKindNeutral = 0,
	UGTableButtonKindDestructive,
	UGTableButtonKindPositive
};

typedef NS_ENUM(NSInteger, UGTableColourRole) {
	UGTableColourRoleBackground = 0,
	UGTableColourRoleSeparator,
	UGTableColourRoleGroupedSeparator
};

typedef NS_ENUM(NSInteger, UGTableFooterTone) {
	UGTableFooterToneNeutral = 0,
	UGTableFooterTonePositive,
	UGTableFooterToneNegative
};

@protocol UGTableEnvironment <NSObject>

- (UIColor *)tableColourForRole:(UGTableColourRole)role style:(UGTableStyle)style;

- (UIColor *)listBackgroundColour;
- (UIColor *)separatorColour;
- (UIColor *)groupedSeparatorColour;
- (UIColor *)primaryTextColour;
- (UIColor *)secondaryTextColour;
- (UIColor *)cellDetailColour;
- (UIColor *)accentColour;
- (UIColor *)groupedActionColour;
- (UIColor *)groupedInfoColour;
- (UIColor *)groupedDestructiveColour;
- (UIColor *)groupedDisabledColour;
- (UIColor *)groupedTitleColour;
- (UIColor *)groupedListBackground;
- (NSTextAlignment)leadingTextAlignment;
- (CGFloat)actionRowHeight;

- (void)styleCell:(UITableViewCell *)cell;
- (void)styleNavigationBar:(UINavigationBar *)bar;
- (void)styleScopeButton:(UIButton *)button selected:(BOOL)selected;
- (UIView *)groupedHeaderViewWithTitle:(NSString *)title width:(CGFloat)width;
- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width;
- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width tone:(UGTableFooterTone)tone;
- (CGFloat)groupedCommentHeightForText:(NSString *)text width:(CGFloat)width;
- (void)setGroupedCommentText:(NSString *)text tone:(UGTableFooterTone)tone inView:(UIView *)view;

- (UIBarButtonItem *)headerBarButtonItemWithTitle:(NSString *)title bold:(BOOL)bold target:(id)target action:(SEL)action;
- (UIButton *)actionButtonWithTitle:(NSString *)title kind:(UGTableButtonKind)kind target:(id)target action:(SEL)action;
- (UIButton *)actionButtonInCell:(UITableViewCell *)cell title:(NSString *)title kind:(UGTableButtonKind)kind target:(id)target action:(SEL)action;
- (void)setActionButton:(UIButton *)button enabled:(BOOL)enabled;
- (void)removeActionButtonFromCell:(UITableViewCell *)cell;

- (NSString *)localizedDone;
- (NSString *)localizedEdit;
- (NSString *)localizedCancel;
- (NSString *)localizedClose;
- (NSString *)localizedRetry;
- (NSString *)localizedJustNow;
- (NSString *)localizedMinutesAgo:(NSInteger)minutes;
- (NSString *)localizedHoursAgo:(NSInteger)hours;

- (void)presentErrorText:(NSString *)text;
- (void)presentAlertText:(NSString *)text;
- (void)presentAlertTitle:(NSString *)title text:(NSString *)text;
- (void)presentToastText:(NSString *)text inView:(UIView *)view;
- (void)presentConfirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button fromRect:(CGRect)rect inView:(UIView *)view perform:(void (^)(void))perform;
- (void)presentPromptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(UGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform;
- (id)presentChoiceWithTitle:(NSString *)title titles:(NSArray *)titles target:(id)target fromRect:(CGRect)rect inView:(UIView *)view selected:(void (^)(NSInteger index))selected;

- (UILabel *)headerNameLabelWithFrame:(CGRect)frame;
- (UILabel *)headerStatusLabelWithFrame:(CGRect)frame;
- (void)applyStatusDate:(long long)date toLabel:(UILabel *)label;
- (UIView *)unreadBadgeWithCount:(NSInteger)count;
- (UIView *)failureViewWithText:(NSString *)text retry:(dispatch_block_t)retry;
- (UIView *)richFooterViewWithText:(NSAttributedString *)text width:(CGFloat)width link:(void (^)(NSDictionary *link))link;
- (CGFloat)richFooterHeightForText:(NSAttributedString *)text width:(CGFloat)width;

@end

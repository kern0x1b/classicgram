#import <UIKit/UIKit.h>
#import "UGTableAvatarSource.h"
#import "UGTableScreen.h"

typedef NS_ENUM(NSInteger, UGTableButtonKind) {
	UGTableButtonKindNeutral = 0,
	UGTableButtonKindDestructive,
	UGTableButtonKindPositive
};

typedef NS_ENUM(NSInteger, UGAvatarImageSource) {
	UGAvatarImageSourceCamera = 0,
	UGAvatarImageSourceLibrary
};

@protocol UGTableEnvironment <NSObject>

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
- (CGFloat)avatarRowHeight;
- (CGFloat)avatarCornerRadius;

- (void)styleCell:(UITableViewCell *)cell;
- (void)styleNavigationBar:(UINavigationBar *)bar;
- (void)styleScopeButton:(UIButton *)button selected:(BOOL)selected;
- (UIView *)groupedHeaderViewWithTitle:(NSString *)title width:(CGFloat)width;
- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width;
- (UIView *)groupedCommentViewWithText:(NSString *)text width:(CGFloat)width positive:(BOOL)positive;
- (CGFloat)groupedCommentHeightForText:(NSString *)text width:(CGFloat)width;
- (void)setGroupedCommentText:(NSString *)text positive:(BOOL)positive inView:(UIView *)view;

- (UIBarButtonItem *)headerBarButtonItemWithTitle:(NSString *)title bold:(BOOL)bold target:(id)target action:(SEL)action;
- (UIButton *)actionButtonWithTitle:(NSString *)title kind:(UGTableButtonKind)kind target:(id)target action:(SEL)action;
- (UIButton *)actionButtonInCell:(UITableViewCell *)cell title:(NSString *)title kind:(UGTableButtonKind)kind target:(id)target action:(SEL)action;
- (void)setActionButton:(UIButton *)button enabled:(BOOL)enabled;
- (void)removeActionButtonFromCell:(UITableViewCell *)cell;

- (NSString *)localizedDone;
- (NSString *)localizedEdit;
- (NSString *)localizedCancel;
- (NSString *)localizedClose;
- (NSString *)localizedJustNow;
- (NSString *)localizedMinutesAgo:(NSInteger)minutes;
- (NSString *)localizedHoursAgo:(NSInteger)hours;

- (void)presentErrorText:(NSString *)text;
- (void)presentAlertText:(NSString *)text;
- (void)presentAlertTitle:(NSString *)title text:(NSString *)text;
- (void)presentToastText:(NSString *)text inView:(UIView *)view;
- (void)presentConfirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform;
- (void)presentPromptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(UGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform;
- (id)presentChoiceWithTitle:(NSString *)title titles:(NSArray *)titles target:(id)target fromRect:(CGRect)rect inView:(UIView *)view selected:(void (^)(NSInteger index))selected;

- (id<UGTableAvatarSource>)newAvatarSource;
- (BOOL)isImageSourceAvailable:(UGAvatarImageSource)source;
- (void)presentImagePickerForSource:(UGAvatarImageSource)source anchorRect:(CGRect)anchorRect inView:(UIView *)view completion:(void (^)(UIImage *image))completion;
- (UILabel *)headerNameLabelWithFrame:(CGRect)frame;
- (UILabel *)headerStatusLabelWithFrame:(CGRect)frame;
- (void)applyStatusDate:(long long)date toLabel:(UILabel *)label;
- (UIView *)unreadBadgeWithCount:(NSInteger)count;
- (UIView *)richFooterViewWithText:(NSAttributedString *)text width:(CGFloat)width link:(void (^)(NSDictionary *link))link;
- (CGFloat)richFooterHeightForText:(NSAttributedString *)text width:(CGFloat)width;

@end

#import <Foundation/Foundation.h>
#import "UGTableSlot.h"

@class UIImage;

typedef NS_ENUM(NSInteger, UGTableRowKind) {
	UGTableRowKindValue,
	UGTableRowKindDisclosure,
	UGTableRowKindSwitch,
	UGTableRowKindAction,
	UGTableRowKindDestructiveAction,
	UGTableRowKindLink,
	UGTableRowKindChoice,
	UGTableRowKindSubtitle,
	UGTableRowKindAvatar,
	UGTableRowKindImage,
	UGTableRowKindText,
	UGTableRowKindComponent
};

typedef NS_ENUM(NSInteger, UGTableTextSanitizer) {
	UGTableTextSanitizerNone,
	UGTableTextSanitizerUsername,
	UGTableTextSanitizerPhone
};

typedef NS_ENUM(NSInteger, UGTableRowTone) {
	UGTableRowToneNormal,
	UGTableRowTonePrimary,
	UGTableRowToneMuted,
	UGTableRowToneAccent,
	UGTableRowToneInfo,
	UGTableRowToneDestructive,
	UGTableRowToneDisabled
};

// How a text field capitalizes what the user types; the controller maps it to the keyboard.
typedef NS_ENUM(NSInteger, UGTableTextCapitalization) {
	UGTableTextCapitalizationNone,
	UGTableTextCapitalizationWords,
	UGTableTextCapitalizationSentences,
	UGTableTextCapitalizationAllCharacters
};

typedef NS_ENUM(NSInteger, UGTableTextStyle) {
	UGTableTextStyleDefault,
	UGTableTextStyleSystem,
	UGTableTextStyleBold17,
	UGTableTextStyleRegular15,
	UGTableTextStyleRegular12,
	UGTableTextStyleRegular24,
	UGTableTextStyleRegular28,
	UGTableTextStyleBold14,
	UGTableTextStyleRegular16,
	UGTableTextStyleBold15
};

@interface UGTableRow : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, assign, readonly) UGTableRowKind kind;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, assign) BOOL copyable;
@property (nonatomic, assign) UGTableRowTone tone;
@property (nonatomic, copy) dispatch_block_t action;
@property (nonatomic, copy) void (^accessoryAction)(NSIndexPath *indexPath);
@property (nonatomic, copy) dispatch_block_t removeAction;
@property (nonatomic, copy) NSString *removeTitle;
@property (nonatomic, copy) dispatch_block_t dismissAction;
@property (nonatomic, copy) void (^switchChanged)(BOOL on);
@property (nonatomic, copy) NSArray *choiceOptions;
@property (nonatomic, assign) NSInteger choiceCurrent;
@property (nonatomic, copy) NSString *choiceTitle;
@property (nonatomic, copy) void (^choose)(NSInteger value);
@property (nonatomic, assign) int64_t avatarUserId;
@property (nonatomic, assign) int64_t avatarChatId;
@property (nonatomic, assign) BOOL avatarIsChat;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, assign) UGTableTextStyle titleStyle;
@property (nonatomic, assign) UGTableTextStyle detailStyle;
@property (nonatomic, assign) NSInteger titleLines;
@property (nonatomic, assign) NSInteger detailLines;
@property (nonatomic, assign) BOOL disclosed;
@property (nonatomic, assign) UGTableRowTone detailTone;
@property (nonatomic, assign) BOOL checked;
@property (nonatomic, assign) BOOL marked;
@property (nonatomic, copy) dispatch_block_t markerAction;
@property (nonatomic, copy) NSString *textValue;
@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic, assign) BOOL numericText;
@property (nonatomic, assign) BOOL secureText;
@property (nonatomic, assign) BOOL emailText;
@property (nonatomic, assign) NSInteger textLimit;
@property (nonatomic, assign) BOOL returnsToNext;
// Set when the spec names the capitalization; otherwise the field keeps the keyboard's default.
@property (nonatomic, assign) BOOL overridesCapitalization;
@property (nonatomic, assign) UGTableTextCapitalization textCapitalization;
// The font the text field draws its text in; the default is the 17-point system font.
@property (nonatomic, assign) UGTableTextStyle textFieldStyle;
@property (nonatomic, assign) BOOL fillsRow;
@property (nonatomic, assign) BOOL focusesOnShow;
@property (nonatomic, copy) dispatch_block_t submitAction;
@property (nonatomic, copy) dispatch_block_t focusAction;
@property (nonatomic, copy) dispatch_block_t blurAction;
@property (nonatomic, copy) NSString *prefillText;
@property (nonatomic, assign) BOOL titleColumn;
@property (nonatomic, assign) BOOL removeControl;
@property (nonatomic, copy) NSString *trailingText;
@property (nonatomic, assign) NSInteger unreadBadge;
@property (nonatomic, copy) dispatch_block_t longPressAction;
@property (nonatomic, copy) dispatch_block_t displayAction;
@property (nonatomic, copy) dispatch_block_t endDisplayAction;
@property (nonatomic, copy) void (^textChanged)(NSString *text);
@property (nonatomic, copy) NSString *textPrefix;
@property (nonatomic, assign) BOOL disabled;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, assign) BOOL exactText;
@property (nonatomic, assign) UGTableTextSanitizer textSanitizer;
@property (nonatomic, assign) NSTimeInterval debounceDelay;
@property (nonatomic, copy) dispatch_block_t debounceAction;
@property (nonatomic, assign) NSInteger componentHeight;
@property (nonatomic, strong) id<UGTableSlotData> componentData;

+ (instancetype)valueRowWithIdentifier:(NSString *)identifier
								 title:(NSString *)title
								detail:(NSString *)detail
							  copyable:(BOOL)copyable;

+ (instancetype)disclosureRowWithIdentifier:(NSString *)identifier
									  title:(NSString *)title
									 detail:(NSString *)detail
									 action:(dispatch_block_t)action;

+ (instancetype)switchRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
									 on:(BOOL)on
								changed:(void (^)(BOOL on))changed;

+ (instancetype)choiceRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
								current:(NSInteger)current
								options:(NSArray *)options
								 choose:(void (^)(NSInteger value))choose;

+ (instancetype)linkRowWithIdentifier:(NSString *)identifier
								title:(NSString *)title
								 tone:(UGTableRowTone)tone
							   action:(dispatch_block_t)action;

+ (instancetype)actionRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
								enabled:(BOOL)enabled
								 action:(dispatch_block_t)action;

+ (instancetype)subtitleRowWithIdentifier:(NSString *)identifier
									title:(NSString *)title
								 subtitle:(NSString *)subtitle
								   action:(dispatch_block_t)action;

+ (instancetype)avatarRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
							   subtitle:(NSString *)subtitle
								 userId:(int64_t)userId
								 action:(dispatch_block_t)action;

+ (instancetype)chatAvatarRowWithIdentifier:(NSString *)identifier
									  title:(NSString *)title
								   subtitle:(NSString *)subtitle
									 chatId:(int64_t)chatId
									 action:(dispatch_block_t)action;

+ (instancetype)imageRowWithIdentifier:(NSString *)identifier
								 title:(NSString *)title
							  subtitle:(NSString *)subtitle
								 image:(UIImage *)image
								action:(dispatch_block_t)action;

+ (instancetype)destructiveRowWithIdentifier:(NSString *)identifier
									   title:(NSString *)title
									 enabled:(BOOL)enabled
									  action:(dispatch_block_t)action;

+ (instancetype)textRowWithIdentifier:(NSString *)identifier
								title:(NSString *)title
								 text:(NSString *)text
						  placeholder:(NSString *)placeholder
							  numeric:(BOOL)numeric
							   secure:(BOOL)secure
							  changed:(void (^)(NSString *text))changed;

+ (instancetype)componentRowWithIdentifier:(NSString *)identifier
									height:(NSInteger)height
									  data:(id<UGTableSlotData>)data;

+ (NSString *)sanitizedText:(NSString *)text sanitizer:(UGTableTextSanitizer)sanitizer;

- (instancetype)checkedWhen:(BOOL)checked;

- (instancetype)accessoryTappedWith:(void (^)(NSIndexPath *indexPath))tap;

- (instancetype)removableWhen:(BOOL)removable title:(NSString *)title action:(dispatch_block_t)action;

- (instancetype)markedWhen:(BOOL)marked tappedWith:(dispatch_block_t)tap;

- (instancetype)destructiveTitleWhen:(BOOL)destructive;

- (instancetype)withTitleTone:(UGTableRowTone)tone;

- (instancetype)withDetailTone:(UGTableRowTone)tone;

- (instancetype)wrappingTitleToLines:(NSInteger)titleLines;

- (instancetype)emailKeyboardWhen:(BOOL)email;

- (instancetype)disabledWhen:(BOOL)disabled;

- (instancetype)enabledWhen:(BOOL)enabled;

- (instancetype)busyWhen:(BOOL)busy;

- (instancetype)prefixedWith:(NSString *)prefix;

- (instancetype)withoutCorrection;

- (instancetype)tappedWith:(dispatch_block_t)tap;

- (instancetype)sanitizedWith:(UGTableTextSanitizer)sanitizer;

- (instancetype)debouncedWithDelay:(NSTimeInterval)delay action:(dispatch_block_t)action;

- (instancetype)limitedToLength:(NSInteger)length;

- (instancetype)returningToNext;

- (instancetype)capitalizedAs:(UGTableTextCapitalization)capitalization;

- (instancetype)styledTextWith:(UGTableTextStyle)style;

- (instancetype)fillingRow;

- (instancetype)focusingOnShow;

- (instancetype)focusingOnShowWhen:(BOOL)focus;

- (instancetype)submittingWith:(dispatch_block_t)submit;

- (instancetype)focusedWith:(dispatch_block_t)focus;

- (instancetype)blurredWith:(dispatch_block_t)blur;

- (instancetype)prefilledWith:(NSString *)text;

- (instancetype)withTitleColumn;

- (instancetype)withRemoveControl;
- (instancetype)withTrailingText:(NSString *)text;
- (instancetype)withUnreadBadge:(NSInteger)count;
- (instancetype)dismissedWith:(dispatch_block_t)dismiss;
- (instancetype)longPressedWith:(dispatch_block_t)longPress;
- (instancetype)withDetail:(NSString *)detail;
- (instancetype)withChoiceTitle:(NSString *)title;
- (instancetype)displayedWith:(dispatch_block_t)display;
- (instancetype)endDisplayedWith:(dispatch_block_t)endDisplay;

- (instancetype)styledWithTitleStyle:(UGTableTextStyle)titleStyle
						 detailStyle:(UGTableTextStyle)detailStyle
						 detailLines:(NSInteger)detailLines
						   disclosed:(BOOL)disclosed;

@end

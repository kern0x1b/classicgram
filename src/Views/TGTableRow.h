#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@class UIImage;

typedef NS_ENUM(NSInteger, TGTableRowKind) {
	TGTableRowKindValue,
	TGTableRowKindDisclosure,
	TGTableRowKindSwitch,
	TGTableRowKindAction,
	TGTableRowKindDestructiveAction,
	TGTableRowKindLink,
	TGTableRowKindChoice,
	TGTableRowKindSubtitle,
	TGTableRowKindAvatar,
	TGTableRowKindImage,
	TGTableRowKindText,
	TGTableRowKindComponent
};

typedef NS_ENUM(NSInteger, TGTableTextSanitizer) {
	TGTableTextSanitizerNone,
	TGTableTextSanitizerUsername,
	TGTableTextSanitizerPhone
};

typedef NS_ENUM(NSInteger, TGTableRowTone) {
	TGTableRowToneNormal,
	TGTableRowTonePrimary,
	TGTableRowToneMuted,
	TGTableRowToneAccent,
	TGTableRowToneInfo,
	TGTableRowToneDestructive,
	TGTableRowToneDisabled
};

typedef NS_ENUM(NSInteger, TGTableTextStyle) {
	TGTableTextStyleDefault,
	TGTableTextStyleSystem,
	TGTableTextStyleBold17,
	TGTableTextStyleRegular15,
	TGTableTextStyleRegular12,
	TGTableTextStyleRegular24,
	TGTableTextStyleRegular28,
	TGTableTextStyleBold14,
	TGTableTextStyleRegular16
};

@interface TGTableRow : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, assign, readonly) TGTableRowKind kind;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, assign) BOOL copyable;
@property (nonatomic, assign) TGTableRowTone tone;
@property (nonatomic, copy) dispatch_block_t action;
@property (nonatomic, copy) void (^accessoryAction)(NSIndexPath *indexPath);
@property (nonatomic, copy) dispatch_block_t removeAction;
@property (nonatomic, copy) NSString *removeTitle;
@property (nonatomic, copy) dispatch_block_t dismissAction;
@property (nonatomic, copy) void (^switchChanged)(BOOL on);
@property (nonatomic, copy) NSArray *choiceOptions;
@property (nonatomic, assign) NSInteger choiceCurrent;
@property (nonatomic, copy) void (^choose)(NSInteger value);
@property (nonatomic, assign) int64_t avatarUserId;
@property (nonatomic, assign) int64_t avatarChatId;
@property (nonatomic, assign) BOOL avatarIsChat;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, assign) TGTableTextStyle titleStyle;
@property (nonatomic, assign) TGTableTextStyle detailStyle;
@property (nonatomic, assign) NSInteger titleLines;
@property (nonatomic, assign) NSInteger detailLines;
@property (nonatomic, assign) BOOL disclosed;
@property (nonatomic, assign) TGTableRowTone detailTone;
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
@property (nonatomic, assign) BOOL fillsRow;
@property (nonatomic, assign) BOOL focusesOnShow;
@property (nonatomic, copy) dispatch_block_t submitAction;
@property (nonatomic, copy) dispatch_block_t focusAction;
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
@property (nonatomic, assign) TGTableTextSanitizer textSanitizer;
@property (nonatomic, assign) NSTimeInterval debounceDelay;
@property (nonatomic, copy) dispatch_block_t debounceAction;
@property (nonatomic, assign) NSInteger componentHeight;
@property (nonatomic, strong) id<TGTableSlotData> componentData;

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
								 tone:(TGTableRowTone)tone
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
									  data:(id<TGTableSlotData>)data;

+ (NSString *)sanitizedText:(NSString *)text sanitizer:(TGTableTextSanitizer)sanitizer;

- (instancetype)checkedWhen:(BOOL)checked;

- (instancetype)markedWhen:(BOOL)marked tappedWith:(dispatch_block_t)tap;

- (instancetype)destructiveTitleWhen:(BOOL)destructive;

- (instancetype)withTitleTone:(TGTableRowTone)tone;

- (instancetype)withDetailTone:(TGTableRowTone)tone;

- (instancetype)wrappingTitleToLines:(NSInteger)titleLines;

- (instancetype)emailKeyboardWhen:(BOOL)email;

- (instancetype)disabledWhen:(BOOL)disabled;

- (instancetype)enabledWhen:(BOOL)enabled;

- (instancetype)busyWhen:(BOOL)busy;

- (instancetype)prefixedWith:(NSString *)prefix;

- (instancetype)withoutCorrection;

- (instancetype)tappedWith:(dispatch_block_t)tap;

- (instancetype)sanitizedWith:(TGTableTextSanitizer)sanitizer;

- (instancetype)debouncedWithDelay:(NSTimeInterval)delay action:(dispatch_block_t)action;

- (instancetype)limitedToLength:(NSInteger)length;

- (instancetype)returningToNext;

- (instancetype)fillingRow;

- (instancetype)focusingOnShow;

- (instancetype)submittingWith:(dispatch_block_t)submit;

- (instancetype)focusedWith:(dispatch_block_t)focus;

- (instancetype)prefilledWith:(NSString *)text;

- (instancetype)withTitleColumn;

- (instancetype)withRemoveControl;
- (instancetype)withTrailingText:(NSString *)text;
- (instancetype)withUnreadBadge:(NSInteger)count;
- (instancetype)dismissedWith:(dispatch_block_t)dismiss;
- (instancetype)longPressedWith:(dispatch_block_t)longPress;

- (instancetype)styledWithTitleStyle:(TGTableTextStyle)titleStyle
						 detailStyle:(TGTableTextStyle)detailStyle
						 detailLines:(NSInteger)detailLines
						   disclosed:(BOOL)disclosed;

@end

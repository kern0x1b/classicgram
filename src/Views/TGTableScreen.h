#import <Foundation/Foundation.h>
#import "TGSegmentedMetrics.h"
#import "TGTableSection.h"

@class UIImage;
@class UIViewController;

typedef NS_ENUM(NSInteger, TGTableSeparatorStyle) {
	TGTableSeparatorSystem,
	TGTableSeparatorGrouped,
	TGTableSeparatorNone
};

typedef NS_ENUM(NSInteger, TGSegmentedBarBackground) {
	TGSegmentedBarBackgroundPlate,
	TGSegmentedBarBackgroundList,
	TGSegmentedBarBackgroundScope
};

typedef NS_ENUM(NSInteger, TGTableAlignmentStyle) {
	TGTableAlignmentSystem,
	TGTableAlignmentLeading
};

typedef NS_ENUM(NSInteger, TGTableLinkHighlightStyle) {
	TGTableLinkHighlightSystem,
	TGTableLinkHighlightWhite
};

typedef NS_ENUM(NSInteger, TGTableStyle) {
	TGTableStyleGrouped,
	TGTableStylePlain
};

typedef NS_ENUM(NSInteger, TGTableAppearStyle) {
	TGTableAppearKeep,
	TGTableAppearReload
};

typedef struct {
	TGTableSeparatorStyle separator;
	TGTableAlignmentStyle alignment;
	TGTableLinkHighlightStyle linkHighlight;
	TGTableAppearStyle appear;
	CGFloat untitledHeaderHeight;
	CGFloat untitledFooterHeight;
	CGFloat rowHeight;
} TGTableFidelity;

extern const CGFloat TGTableFidelityUIKit;

TGTableFidelity TGTableFidelityMake(TGTableSeparatorStyle separator, TGTableAlignmentStyle alignment,
	TGTableLinkHighlightStyle linkHighlight, TGTableAppearStyle appear,
	CGFloat untitledHeaderHeight, CGFloat untitledFooterHeight, CGFloat rowHeight);

typedef NS_OPTIONS(NSUInteger, TGTableRequestPolicy) {
	TGTableRequestPolicyNone = 0,
	TGTableRequestPolicyReload = 1 << 0,
	TGTableRequestPolicyPop = 1 << 1,
	TGTableRequestPolicyAlert = 1 << 2
};

typedef NS_ENUM(NSInteger, TGTableKeyboard) {
	TGTableKeyboardText,
	TGTableKeyboardNumber
};

@class TGTableScreen;

@protocol TGTableScreenOwner <NSObject>

- (void)screen:(TGTableScreen *)screen requestFinishedWithPolicy:(TGTableRequestPolicy)policy errorText:(NSString *)errorText;
- (void)screen:(TGTableScreen *)screen confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform;
- (void)screen:(TGTableScreen *)screen promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(TGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform;
- (void)screen:(TGTableScreen *)screen openURL:(NSString *)url;
- (void)screen:(TGTableScreen *)screen pushController:(UIViewController *)controller;

@end

@interface TGTableScreen : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *copiedText;
@property (nonatomic, assign, readonly) TGTableFidelity fidelity;
@property (nonatomic, strong, readonly) NSArray *sections;
@property (nonatomic, assign) BOOL closesWithDone;
@property (nonatomic, assign) BOOL editable;
@property (nonatomic, assign) BOOL editableLeft;
@property (nonatomic, copy) NSArray *leftBarItems;
@property (nonatomic, copy) NSArray *rightBarItems;
@property (nonatomic, copy) NSString *searchPlaceholder;
@property (nonatomic, copy) void (^searchChanged)(NSString *text);
@property (nonatomic, copy) dispatch_block_t searchSubmitted;
@property (nonatomic, copy) NSString *searchStatus;
@property (nonatomic, assign) BOOL searchHidden;
@property (nonatomic, assign) BOOL revealsChecked;
@property (nonatomic, copy) NSString *intro;
@property (nonatomic, strong) id<TGTableSlotData> tableHeaderSlotData;
@property (nonatomic, assign) CGFloat tableHeaderSlotHeight;
@property (nonatomic, copy) NSArray *sectionIndexTitles;
@property (nonatomic, copy) NSArray *segmentedTitles;
@property (nonatomic, assign) NSInteger segmentedSelected;
@property (nonatomic, copy) void (^segmentedAction)(NSInteger value);
@property (nonatomic, assign) BOOL segmentedInTop;
@property (nonatomic, assign) BOOL segmentedInBar;
@property (nonatomic, assign) TGSegmentedBarBackground segmentedBarBackground;
@property (nonatomic, assign) CGFloat segmentedBarInset;
@property (nonatomic, assign) NSInteger segmentedShownAbove;
@property (nonatomic, assign) TGSegmentedStyle segmentedStyle;
@property (nonatomic, assign) BOOL segmentedDivided;
@property (nonatomic, assign) BOOL segmentedTouchDown;
@property (nonatomic, copy) NSString *bottomButtonTitle;
@property (nonatomic, assign) BOOL bottomButtonEnabled;
@property (nonatomic, assign) BOOL bottomButtonHidden;
@property (nonatomic, assign) BOOL bottomButtonDestructive;
@property (nonatomic, assign) BOOL bottomButtonPositive;
@property (nonatomic, copy) dispatch_block_t bottomButtonAction;
@property (nonatomic, copy) NSString *emptyTitle;
@property (nonatomic, copy) NSString *emptyText;
@property (nonatomic, strong) UIImage *emptyImage;
@property (nonatomic, copy) NSString *emptyButtonTitle;
@property (nonatomic, copy) dispatch_block_t emptyButtonAction;
@property (nonatomic, copy) dispatch_block_t refreshAction;
@property (nonatomic, weak) id<TGTableScreenOwner> owner;

+ (instancetype)screenWithTitle:(NSString *)title copiedText:(NSString *)copiedText fidelity:(TGTableFidelity)fidelity;

- (void)addSection:(TGTableSection *)section;
- (void)finishRequestWithSuccess:(BOOL)success successPolicy:(TGTableRequestPolicy)successPolicy
	failurePolicy:(TGTableRequestPolicy)failurePolicy errorText:(NSString *)errorText;
- (void)confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform;
- (void)promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(TGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform;
- (void)openURL:(NSString *)url;
- (void)pushController:(UIViewController *)controller;

@end

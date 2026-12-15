#import <Foundation/Foundation.h>
#import "UGSegmentedMetrics.h"
#import "UGTableSection.h"
#import "UGPhotoViewer.h"

@class UIColor;
@class UIImage;
@class UIViewController;

typedef NS_ENUM(NSInteger, UGTableSeparatorStyle) {
	UGTableSeparatorSystem,
	UGTableSeparatorGrouped,
	UGTableSeparatorNone
};

typedef NS_ENUM(NSInteger, UGSegmentedBarBackground) {
	UGSegmentedBarBackgroundPlate,
	UGSegmentedBarBackgroundList,
	UGSegmentedBarBackgroundScope
};

typedef NS_ENUM(NSInteger, UGTableAlignmentStyle) {
	UGTableAlignmentSystem,
	UGTableAlignmentLeading
};

typedef NS_ENUM(NSInteger, UGTableLinkHighlightStyle) {
	UGTableLinkHighlightSystem,
	UGTableLinkHighlightWhite
};

typedef NS_ENUM(NSInteger, UGTableStyle) {
	UGTableStyleGrouped,
	UGTableStylePlain
};

typedef NS_ENUM(NSInteger, UGTableAppearStyle) {
	UGTableAppearKeep,
	UGTableAppearReload
};

typedef struct {
	UGTableSeparatorStyle separator;
	UGTableAlignmentStyle alignment;
	UGTableLinkHighlightStyle linkHighlight;
	UGTableAppearStyle appear;
	CGFloat untitledHeaderHeight;
	CGFloat untitledFooterHeight;
	CGFloat rowHeight;
} UGTableFidelity;

extern const CGFloat UGTableFidelityUIKit;

UGTableFidelity UGTableFidelityMake(UGTableSeparatorStyle separator, UGTableAlignmentStyle alignment,
	UGTableLinkHighlightStyle linkHighlight, UGTableAppearStyle appear,
	CGFloat untitledHeaderHeight, CGFloat untitledFooterHeight, CGFloat rowHeight);

typedef NS_OPTIONS(NSUInteger, UGTableRequestPolicy) {
	UGTableRequestPolicyNone = 0,
	UGTableRequestPolicyReload = 1 << 0,
	UGTableRequestPolicyPop = 1 << 1,
	UGTableRequestPolicyAlert = 1 << 2,
	UGTableRequestPolicyToast = 1 << 3
};

typedef NS_ENUM(NSInteger, UGTableKeyboard) {
	UGTableKeyboardText,
	UGTableKeyboardNumber
};

@class UGTableScreen;

@protocol UGTableScreenOwner <NSObject>

- (void)screen:(UGTableScreen *)screen requestFinishedWithPolicy:(UGTableRequestPolicy)policy errorText:(NSString *)errorText;
- (void)screen:(UGTableScreen *)screen presentResultWithTitle:(NSString *)title message:(NSString *)message;
- (void)screen:(UGTableScreen *)screen confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform;
- (void)screen:(UGTableScreen *)screen promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(UGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform;
- (void)screen:(UGTableScreen *)screen openURL:(NSString *)url;
- (void)screen:(UGTableScreen *)screen pushController:(UIViewController *)controller;

@end

@interface UGTableScreen : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *copiedText;
@property (nonatomic, assign, readonly) UGTableFidelity fidelity;
@property (nonatomic, strong, readonly) NSArray *sections;
@property (nonatomic, assign) BOOL closesWithDone;
@property (nonatomic, assign) BOOL editable;
@property (nonatomic, assign) BOOL editableLeft;
@property (nonatomic, assign) BOOL editableDisabled;
@property (nonatomic, copy) NSArray *leftBarItems;
@property (nonatomic, copy) NSArray *rightBarItems;
@property (nonatomic, copy) NSString *searchPlaceholder;
@property (nonatomic, copy) void (^searchChanged)(NSString *text);
@property (nonatomic, copy) dispatch_block_t searchSubmitted;
@property (nonatomic, copy) NSString *searchStatus;
@property (nonatomic, assign) BOOL searchHidden;
@property (nonatomic, assign) BOOL revealsChecked;
@property (nonatomic, strong) UIColor *background;
@property (nonatomic, assign) BOOL rebuildsOnWidthChange;@property (nonatomic, copy) NSString *intro;
@property (nonatomic, strong) id<UGTableSlotData> tableHeaderSlotData;
@property (nonatomic, assign) CGFloat tableHeaderSlotHeight;
@property (nonatomic, assign) CGFloat tableFooterHeight;
@property (nonatomic, strong) id<UGTableSlotData> tableFooterSlotData;
@property (nonatomic, assign) CGFloat tableFooterSlotHeight;
@property (nonatomic, strong) UGPhotoViewerData *photoViewerData;
@property (nonatomic, copy) NSArray *sectionIndexTitles;
@property (nonatomic, copy) NSArray *segmentedTitles;
@property (nonatomic, assign) NSInteger segmentedSelected;
@property (nonatomic, copy) void (^segmentedAction)(NSInteger value);
@property (nonatomic, assign) BOOL segmentedInTop;
@property (nonatomic, assign) BOOL segmentedInBar;
@property (nonatomic, assign) UGSegmentedBarBackground segmentedBarBackground;
@property (nonatomic, assign) CGFloat segmentedBarInset;
@property (nonatomic, assign) NSInteger segmentedShownAbove;
@property (nonatomic, assign) UGSegmentedStyle segmentedStyle;
@property (nonatomic, assign) BOOL segmentedDivided;
@property (nonatomic, assign) BOOL segmentedTouchDown;
@property (nonatomic, assign) BOOL segmentedAtBottom;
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
@property (nonatomic, copy) dispatch_block_t editingEnded;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) NSString *loadFailedText;
@property (nonatomic, copy) dispatch_block_t loadRetryAction;
@property (nonatomic, weak) id<UGTableScreenOwner> owner;

+ (instancetype)screenWithTitle:(NSString *)title copiedText:(NSString *)copiedText fidelity:(UGTableFidelity)fidelity;

- (void)addSection:(UGTableSection *)section;
- (void)finishRequestWithSuccess:(BOOL)success successPolicy:(UGTableRequestPolicy)successPolicy
	failurePolicy:(UGTableRequestPolicy)failurePolicy errorText:(NSString *)errorText;
- (void)presentResultWithTitle:(NSString *)title message:(NSString *)message;
- (void)confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform;
- (void)promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(UGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform;
- (void)openURL:(NSString *)url;
- (void)pushController:(UIViewController *)controller;

@end

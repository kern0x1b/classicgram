#import <UIKit/UIKit.h>
#import "TDLib.h"
#import "TGMediaViewController.h"
#import "TGMediaTileView.h"
#import "TGMediaGridCell.h"
#import "TGMediaGridRowData.h"
#import "TGMediaListItem.h"
#import "TGTableHostedViewData.h"
#import "TGTableRow.h"
#import "TGTableSection.h"

UIImage *TGMediaMinithumbImage(NSDictionary *item);

@class TDMessage;
@class TGClient;
@class TGViewRecycler;

extern const CGFloat kMediaRowHeight;
extern const CGFloat kMediaBannerHeight;
extern const NSInteger kMediaPageSize;
extern const CGFloat kMediaPageGap;
extern const CGFloat kMediaScopeHeight;
extern const CGFloat kMediaScopeButtonHeight;
extern const CGFloat kMediaTopBarFallbackHeight;

CGFloat TGMediaTopBarHeight(void);
CGFloat TGMediaStatusBarInset(void);

UIImage *TGMediaPauseGlyph(CGSize size);
CGFloat TGMediaFullScreenWidth(void);
NSMutableDictionary *TGMediaPhotoFields(TDPhoto *photo, CGFloat scale);
TDPhoto *TGMediaPhotoForItem(NSDictionary *item);
NSNumber *TGMediaPhotoFileIdForItem(NSDictionary *item, CGFloat width, CGFloat scale);
NSMutableDictionary *TGMediaMovingImageFields(TDThumbnail *thumbnail, TDFile *file,
	int32_t duration, NSString *fileType);
TDMinithumbnail *TGMediaMinithumbForItem(NSDictionary *item);
NSDictionary *TGMediaItemFromMessage(NSDictionary *message);
NSArray *TGMediaScopeTitles(void);
TDSearchMessagesFilter *TGMediaFilterForScope(NSInteger scope);
BOOL TGMediaScopeIsGrid(NSInteger scope);
NSString *TGMediaEmptyTextForScope(NSInteger scope);
NSString *TGMediaMonthForDate(NSInteger date);
NSString *TGMediaDayForDate(NSInteger date);
NSString *TGMediaFirstUrlInText(NSString *text, TDLinkPreview *page);
NSString *TGMediaSenderName(TDMessage *message);
TGMediaListItem *TGMediaListItemFromMessage(NSDictionary *message, NSInteger scope);

@interface TGMediaViewController () <UIDocumentInteractionControllerDelegate>

@property (nonatomic, assign) NSInteger scope;
@property (nonatomic, assign) NSInteger loadToken;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, copy) NSString *typedQuery;
@property (nonatomic, strong) NSMutableArray *scopeButtons;
@property (nonatomic, strong) UIDocumentInteractionController *documentController;
@property (nonatomic, strong) TGViewRecycler *recycler;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, assign) NSInteger itemsPerRow;
@property (nonatomic, assign) int64_t lastMessageId;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL canLoadMore;
@property (nonatomic, assign) BOOL loadedOnce;
@property (nonatomic, copy) NSString *loadFailureText;
@property (nonatomic, copy) NSString *loadMoreFailureText;
@property (nonatomic, strong) id messageObserverToken;

@property (nonatomic, strong) UIControl *banner;
@property (nonatomic, strong) UILabel *bannerTitle;
@property (nonatomic, strong) UILabel *bannerDetail;
@property (nonatomic, assign) BOOL bannerVisible;

@property (nonatomic, strong) NSMutableDictionary *extensionCache;
@property (nonatomic, strong) NSMutableSet *pendingDownloadFileIds;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;

- (void)finishPendingLoad;
- (NSInteger)itemsPerRowForWidth:(CGFloat)width;
- (void)buildMediaSpinner;
@end

@interface TGMediaViewController (Search)

- (void)reloadFromStart;

@end

@interface TGMediaViewController (Loading)

- (void)buildDownloadsBanner;
- (void)loadNextPage;
- (void)installMessageObserver;
- (void)checkForMatchingNewMessageId:(int64_t)messageId;
- (void)prependMatchedMessage:(TDMessage *)message scope:(NSInteger)scope;
- (void)refreshDownloadsBanner;
- (NSInteger)indexOfItemWithMessageId:(int64_t)messageId;
- (TDMessage *)messageOfItem:(id)item;
- (BOOL)replaceItemAtMessageId:(int64_t)messageId withMessage:(NSDictionary *)message;

@end

@interface TGMediaViewController (Table) <TGMediaGridCellDelegate>

- (id)itemWithMessageId:(int64_t)messageId;
- (void)openItemWithMessageId:(int64_t)messageId;
- (void)showDetailsForItemWithMessageId:(int64_t)messageId;
- (void)openChatFocusingMessage:(int64_t)messageId;
- (void)removeItemWithMessageId:(int64_t)messageId;

@end

@interface TGMediaViewController (Actions)

- (void)loadExtensionForMime:(NSString *)mime;
- (void)openItem:(TGMediaListItem *)item;
- (void)showDetailsForItem:(TGMediaListItem *)item;

@end

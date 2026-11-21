#import <Foundation/Foundation.h>
#import "TGStickersContent.h"

@protocol TGStickersItem <NSObject>

@property (nonatomic, readonly, strong) id data;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;

@end

@protocol TGStickersBridge <NSObject>

- (TGStickersContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)pageTitle;
- (BOOL)isGridPage;
- (BOOL)searchVisible;
- (NSString *)shareTitle;
- (BOOL)shareVisible;
- (NSString *)addTitle;
- (BOOL)addVisible;
- (BOOL)toggleEnabled;
- (NSString *)removeTitle;
- (BOOL)removeVisible;
- (NSString *)editStickersTitle;
- (BOOL)editStickersVisible;
- (NSString *)editTitle;
- (BOOL)editBold;
- (BOOL)editVisible;
- (NSString *)bottomTitle;
- (BOOL)bottomEnabled;
- (BOOL)bottomVisible;
- (BOOL)bottomDestructive;
- (BOOL)bottomPositive;
- (BOOL)showsSettings;
- (BOOL)showsPages;
- (BOOL)showsSearchSets;
- (BOOL)showsSets;
- (BOOL)showsRecent;
- (BOOL)showsSubpages;
- (BOOL)showsTwoSectionSets;
- (BOOL)showsArchive;
- (BOOL)showsTrending;
- (BOOL)showsGrid;
- (NSString *)setsHeader;
- (NSString *)setsFooter;
- (NSString *)setsSearchFooter;
- (NSString *)twoSectionFooter;
- (NSString *)archiveFooter;
- (NSString *)trendFooter;
- (BOOL)archiveLoading;
- (BOOL)trendLoading;
- (BOOL)gridLoading;
- (BOOL)archiveHasMore;
- (BOOL)trendHasMore;
- (void)bottomPressed;
- (void)clearRecentReactionsRows;
- (void)clearRecentRows;
- (void)editPressed;
- (void)editStickersPressed;
- (void)loadMoreArchive;
- (void)loadMoreTrending;
- (void)moveSet:(NSInteger)from to:(NSInteger)to;
- (void)removeSet:(NSInteger)value;
- (void)searchChanged:(NSString *)value;
- (void)sharePressed;
- (void)togglePressed;
- (void)selectItem:(id<TGStickersItem>)item;
- (void)toggleItem:(id<TGStickersItem>)item on:(BOOL)on;

@end

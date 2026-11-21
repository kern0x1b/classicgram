#import <Foundation/Foundation.h>
#import "TGStickersBridge.h"

@class TGStickersRow;

@protocol TGStickersListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectArchiveRowsModel:(TGStickersRow *)model;
- (void)selectPageRowsModel:(TGStickersRow *)model;
- (void)selectSearchSetRowsModel:(TGStickersRow *)model;
- (void)selectSetRowsModel:(TGStickersRow *)model;
- (void)selectSettingsRowsModel:(TGStickersRow *)model;
- (void)setSettingsRowsModel:(TGStickersRow *)model on:(BOOL)on;
- (void)selectSubpageRowsModel:(TGStickersRow *)model;
- (void)selectTrendRowsModel:(TGStickersRow *)model;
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

@end

@interface TGStickersListItem : NSObject <TGStickersItem>

@property (nonatomic, strong) id data;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGStickersListBridge : NSObject <TGStickersBridge>

@property (nonatomic, weak) id<TGStickersListHandler> handler;
@property (nonatomic, copy) NSArray *archiveRowsModels;
@property (nonatomic, copy) NSArray *pageRowsModels;
@property (nonatomic, copy) NSArray *searchSetRowsModels;
@property (nonatomic, copy) NSArray *setRowsModels;
@property (nonatomic, copy) NSArray *settingsRowsModels;
@property (nonatomic, copy) NSArray *subpageRowsModels;
@property (nonatomic, copy) NSArray *tileRowsModels;
@property (nonatomic, copy) NSArray *trendRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

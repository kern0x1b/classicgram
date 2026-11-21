#import <Foundation/Foundation.h>
#import "TGStarsOverviewBridge.h"

@class TGStarsRowModel;

@protocol TGStarsOverviewListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectGiftRowsModel:(TGStarsRowModel *)model;
- (void)selectGiftToolRowsModel:(TGStarsRowModel *)model;
- (void)selectMoreRowsModel:(TGStarsRowModel *)model;
- (void)selectSubscriptionRowsModel:(TGStarsRowModel *)model;
- (void)selectTransactionRowsModel:(TGStarsRowModel *)model;
- (NSString *)screenTitle;
- (NSString *)reloadTitle;
- (NSString *)balanceFooter;
- (NSString *)transactionsHeader;
- (NSString *)transactionsFooter;
- (NSString *)subscriptionsHeader;
- (NSString *)subscriptionsFooter;
- (NSString *)giftsHeader;
- (NSString *)giftsFooter;
- (NSString *)giftToolsHeader;
- (NSString *)giftToolsFooter;
- (NSString *)moreHeader;
- (NSString *)moreFooter;
- (void)reloadTapped;

@end

@interface TGStarsOverviewListItem : NSObject <TGStarsOverviewItem>

@property (nonatomic, assign) BOOL destructive;
@property (nonatomic, assign) BOOL disabled;
@property (nonatomic, assign) BOOL disclosure;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) long long height;
@property (nonatomic, assign) long long itemIndex;
@property (nonatomic, assign) long long position;
@property (nonatomic, strong) id slot;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGStarsOverviewListBridge : NSObject <TGStarsOverviewBridge>

@property (nonatomic, weak) id<TGStarsOverviewListHandler> handler;
@property (nonatomic, copy) NSArray *balanceRowsModels;
@property (nonatomic, copy) NSArray *giftRowsModels;
@property (nonatomic, copy) NSArray *giftToolRowsModels;
@property (nonatomic, copy) NSArray *moreRowsModels;
@property (nonatomic, copy) NSArray *subscriptionRowsModels;
@property (nonatomic, copy) NSArray *transactionRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

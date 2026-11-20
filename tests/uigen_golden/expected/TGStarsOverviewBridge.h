#import <Foundation/Foundation.h>
#import "TGStarsOverviewContent.h"

@protocol TGStarsOverviewItem <NSObject>

@property (nonatomic, readonly, assign) BOOL destructive;
@property (nonatomic, readonly, assign) BOOL disabled;
@property (nonatomic, readonly, assign) BOOL disclosure;
@property (nonatomic, readonly, assign) BOOL enabled;
@property (nonatomic, readonly, assign) long long height;
@property (nonatomic, readonly, assign) long long itemIndex;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, strong) id slot;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStarsOverviewBridge <NSObject>

- (TGStarsOverviewContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)selectItem:(id<TGStarsOverviewItem>)item;

@end

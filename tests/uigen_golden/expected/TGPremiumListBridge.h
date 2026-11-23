#import <Foundation/Foundation.h>
#import "TGPremiumListContent.h"

@protocol TGPremiumListItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isLevel;
@property (nonatomic, readonly, assign) BOOL isLoadMore;
@property (nonatomic, readonly, assign) BOOL isPlain;
@property (nonatomic, readonly, assign) BOOL isTappable;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGPremiumListBridge <NSObject>

- (TGPremiumListContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)statusText;
- (BOOL)isLoadingWithoutRows;
- (void)selectItem:(id<TGPremiumListItem>)item;

@end

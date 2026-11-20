#import <Foundation/Foundation.h>
#import "TGOwnedSetsContent.h"

@protocol TGOwnedSetsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *countText;
@property (nonatomic, readonly, strong) id cover;
@property (nonatomic, readonly, assign) long long setId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGOwnedSetsBridge <NSObject>

- (TGOwnedSetsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)setsFooter;
- (BOOL)isLoading;
- (BOOL)canLoadMore;
- (void)createTapped;
- (void)loadMoreSets;
- (void)selectItem:(id<TGOwnedSetsItem>)item;

@end

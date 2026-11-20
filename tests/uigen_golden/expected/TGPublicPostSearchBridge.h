#import <Foundation/Foundation.h>
#import "TGPublicPostSearchContent.h"

@protocol TGPublicPostSearchItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGPublicPostSearchBridge <NSObject>

- (TGPublicPostSearchContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)statusText;
- (NSString *)paidSearchTitle;
- (BOOL)showsPaidSearch;
- (BOOL)canLoadMore;
- (BOOL)isLoading;
- (void)loadMorePosts;
- (void)paidSearchPressed;
- (void)queryChanged:(NSString *)value;
- (void)runSearch;
- (void)selectItem:(id<TGPublicPostSearchItem>)item;

@end

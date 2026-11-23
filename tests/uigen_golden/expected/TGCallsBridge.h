#import <Foundation/Foundation.h>
#import "TGCallsContent.h"

@protocol TGCallsItem <NSObject>

@property (nonatomic, readonly, strong) id group;
@property (nonatomic, readonly, strong) id photo;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGCallsBridge <NSObject>

- (TGCallsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSArray *)modeTitles;
- (NSInteger)modeIndex;
- (NSString *)clearTitle;
- (NSString *)rightTitle;
- (BOOL)hasCalls;
- (BOOL)isTabRoot;
- (BOOL)isLoading;
- (BOOL)didFail;
- (NSString *)emptyText;
- (BOOL)canLoadMore;
- (void)clearHistoryTapped;
- (void)loadMore;
- (void)rightPressed;
- (void)selectMode:(NSInteger)value;
- (void)selectItem:(id<TGCallsItem>)item;

@end

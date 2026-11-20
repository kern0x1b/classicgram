#import <Foundation/Foundation.h>
#import "TGPublicPostSearchBridge.h"

@class TGPublicPostRowModel;

@protocol TGPublicPostSearchListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGPublicPostRowModel *)model;
- (NSString *)statusText;
- (NSString *)paidSearchTitle;
- (BOOL)showsPaidSearch;
- (BOOL)canLoadMore;
- (BOOL)isLoading;
- (void)loadMorePosts;
- (void)paidSearchPressed;
- (void)queryChanged:(NSString *)value;
- (void)runSearch;

@end

@interface TGPublicPostSearchListItem : NSObject <TGPublicPostSearchItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGPublicPostRowModel *model;

@end

@interface TGPublicPostSearchListBridge : NSObject <TGPublicPostSearchBridge>

@property (nonatomic, weak) id<TGPublicPostSearchListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

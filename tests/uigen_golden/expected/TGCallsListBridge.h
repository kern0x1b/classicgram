#import <Foundation/Foundation.h>
#import "TGCallsBridge.h"

@class TGCallsRowModel;

@protocol TGCallsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGCallsRowModel *)model;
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

@end

@interface TGCallsListItem : NSObject <TGCallsItem>

@property (nonatomic, strong) id group;
@property (nonatomic, strong) id photo;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) TGCallsRowModel *model;

@end

@interface TGCallsListBridge : NSObject <TGCallsBridge>

@property (nonatomic, weak) id<TGCallsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

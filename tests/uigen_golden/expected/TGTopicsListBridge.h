#import <Foundation/Foundation.h>
#import "TGTopicsBridge.h"

@class TGTopicRowModel;

@protocol TGTopicsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectPinnedModel:(TGTopicRowModel *)model;
- (void)removePinnedModel:(TGTopicRowModel *)model;
- (void)longPressPinnedModel:(TGTopicRowModel *)model;
- (void)selectTopicsModel:(TGTopicRowModel *)model;
- (void)removeTopicsModel:(TGTopicRowModel *)model;
- (void)longPressTopicsModel:(TGTopicRowModel *)model;
- (NSString *)screenTitle;
- (BOOL)showsPinnedSection;
- (BOOL)hasMoreTopics;
- (BOOL)showsNewTopicButton;
- (BOOL)isReordering;
- (void)finishReordering;
- (void)loadMoreTopics;
- (void)moveFrom:(NSInteger)from to:(NSInteger)to;
- (void)newTopicPressed;
- (void)reloadTopics;
- (void)searchChanged:(NSString *)value;
- (void)searchSubmitted;

@end

@interface TGTopicsListItem : NSObject <TGTopicsItem>

@property (nonatomic, strong) id avatar;
@property (nonatomic, assign) BOOL canDelete;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, strong) id topic;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGTopicsListBridge : NSObject <TGTopicsBridge>

@property (nonatomic, weak) id<TGTopicsListHandler> handler;
@property (nonatomic, copy) NSArray *pinnedModels;
@property (nonatomic, copy) NSArray *topicsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

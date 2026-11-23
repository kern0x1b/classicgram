#import <Foundation/Foundation.h>
#import "TGTopicsContent.h"

@protocol TGTopicsItem <NSObject>

@property (nonatomic, readonly, strong) id avatar;
@property (nonatomic, readonly, assign) BOOL canDelete;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, strong) id topic;

@end

@protocol TGTopicsBridge <NSObject>

- (TGTopicsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)selectItem:(id<TGTopicsItem>)item;
- (void)longPressItem:(id<TGTopicsItem>)item;
- (void)removeItem:(id<TGTopicsItem>)item;

@end

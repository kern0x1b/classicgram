#import <Foundation/Foundation.h>
#import "TGSavedMessagesContent.h"

@protocol TGSavedMessagesItem <NSObject>

@property (nonatomic, readonly, assign) NSInteger height;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, strong) id rowData;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGSavedMessagesBridge <NSObject>

- (TGSavedMessagesContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)barTitle;
- (NSArray *)scopeTitles;
- (NSInteger)scopeIndex;
- (BOOL)showsReminders;
- (NSInteger)reminderCount;
- (BOOL)showsTopics;
- (BOOL)showsTopicHits;
- (BOOL)showsMessageHits;
- (BOOL)showsMessageTail;
- (BOOL)canLoadMoreTopics;
- (BOOL)canLoadMoreMessages;
- (BOOL)showsStatus;
- (void)barPressed;
- (void)loadMoreMessages;
- (void)moveTopicFrom:(NSInteger)from to:(NSInteger)to;
- (void)reloadTopics;
- (void)scopeSelected:(NSInteger)value;
- (void)searchChanged:(NSString *)value;
- (void)showReminders;
- (void)selectItem:(id<TGSavedMessagesItem>)item;
- (void)longPressItem:(id<TGSavedMessagesItem>)item;

@end

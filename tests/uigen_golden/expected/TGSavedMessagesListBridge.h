#import <Foundation/Foundation.h>
#import "TGSavedMessagesBridge.h"

@class TGSavedRow;

@protocol TGSavedMessagesListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectMessageHitsModel:(TGSavedRow *)model;
- (void)selectTopicHitsModel:(TGSavedRow *)model;
- (void)longPressTopicHitsModel:(TGSavedRow *)model;
- (void)selectTopicsModel:(TGSavedRow *)model;
- (void)longPressTopicsModel:(TGSavedRow *)model;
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

@end

@interface TGSavedMessagesListItem : NSObject <TGSavedMessagesItem>

@property (nonatomic, assign) NSInteger height;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, strong) id rowData;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGSavedMessagesListBridge : NSObject <TGSavedMessagesBridge>

@property (nonatomic, weak) id<TGSavedMessagesListHandler> handler;
@property (nonatomic, copy) NSArray *messageHitsModels;
@property (nonatomic, copy) NSArray *statusRowsModels;
@property (nonatomic, copy) NSArray *topicHitsModels;
@property (nonatomic, copy) NSArray *topicsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

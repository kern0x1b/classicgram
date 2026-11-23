#import <Foundation/Foundation.h>
#import "TGChatEventsBridge.h"

@class TGChatEventRowModel;

@protocol TGChatEventsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGChatEventRowModel *)model;
- (NSString *)screenTitle;
- (NSString *)filterTitle;
- (BOOL)hasMore;
- (void)filterPressed;
- (void)loadNextPage;
- (void)searchChanged:(NSString *)value;
- (void)searchSubmitted;

@end

@interface TGChatEventsListItem : NSObject <TGChatEventsItem>

@property (nonatomic, copy) NSString *body;
@property (nonatomic, assign) long long colourId;
@property (nonatomic, copy) NSString *date;
@property (nonatomic, assign) NSInteger height;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *initials;
@property (nonatomic, assign) BOOL isEvent;
@property (nonatomic, assign) BOOL isFirst;
@property (nonatomic, assign) BOOL isPlainEvent;
@property (nonatomic, assign) BOOL isRetry;
@property (nonatomic, assign) BOOL isSpam;
@property (nonatomic, assign) BOOL isStatus;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, copy) NSString *statusText;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGChatEventRowModel *model;

@end

@interface TGChatEventsListBridge : NSObject <TGChatEventsBridge>

@property (nonatomic, weak) id<TGChatEventsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

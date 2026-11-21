#import <Foundation/Foundation.h>
#import "TGChatEventsContent.h"

@protocol TGChatEventsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *body;
@property (nonatomic, readonly, assign) long long colourId;
@property (nonatomic, readonly, copy) NSString *date;
@property (nonatomic, readonly, assign) NSInteger height;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *initials;
@property (nonatomic, readonly, assign) BOOL isEvent;
@property (nonatomic, readonly, assign) BOOL isFirst;
@property (nonatomic, readonly, assign) BOOL isPlainEvent;
@property (nonatomic, readonly, assign) BOOL isRetry;
@property (nonatomic, readonly, assign) BOOL isSpam;
@property (nonatomic, readonly, assign) BOOL isStatus;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, copy) NSString *statusText;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGChatEventsBridge <NSObject>

- (TGChatEventsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)filterTitle;
- (BOOL)hasMore;
- (void)filterPressed;
- (void)loadNextPage;
- (void)searchChanged:(NSString *)value;
- (void)searchSubmitted;
- (void)selectItem:(id<TGChatEventsItem>)item;

@end

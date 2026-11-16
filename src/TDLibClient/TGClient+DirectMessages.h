#import "TGClient.h"

@class TDDirectMessagesChatTopic;
@class TDMessage;
@class TDUpdateDirectMessagesChatTopic;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGDirectMessagesChatTopicsUpdatedNotification;

@interface TGClient (DirectMessages)

#pragma mark - channel owner setting

- (void)setChat:(int64_t)chatId
	directMessagesGroupEnabled:(BOOL)enabled
					 starCount:(NSInteger)starCount
					completion:(void (^ _Nullable)(BOOL success))completion;

#pragma mark - topics

- (NSArray<TDDirectMessagesChatTopic *> *)cachedDirectMessagesTopicsForChat:(int64_t)chatId;

#pragma mark - sending inside a topic

- (void)sendText:(NSString *)text
				 toChat:(int64_t)chatId
	directMessagesTopic:(int64_t)topicId
				replyTo:(int64_t)replyToId
			  quoteText:(NSString *)quoteText
		  quotePosition:(NSInteger)quotePosition
				options:(NSDictionary *)options
			 completion:(void (^_Nullable)(NSDictionary *_Nullable message))completion;

#pragma mark - live updates

- (void)handleDirectMessagesTopicUpdate:(TDUpdateDirectMessagesChatTopic *)update;

#pragma mark - account switch

- (void)resetDirectMessagesCachesForAccountSwitch;

@end

NS_ASSUME_NONNULL_END

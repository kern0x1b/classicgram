#import "TGClient+DirectMessages.h"
#import "TGMessageReply.h"
#import "TGMessageTopic.h"
#import "TGMessagesDerivation.h"
#import "TDLib.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+Messages.h"
#import "TGClient+Private.h"
#import "TGFlattenMessages.h"

static NSMutableDictionary *TGDMTopicsStore(void) {
	static NSMutableDictionary *store = nil;
	if (!store)
		store = [[NSMutableDictionary alloc] init];
	return store;
}

static void TGDMStoreTopic(TDDirectMessagesChatTopic *topic) {
	NSMutableDictionary *byTopic = TGDMTopicsStore()[@(topic.chatId)];
	if (![byTopic isKindOfClass:NSMutableDictionary.class]) {
		byTopic = [NSMutableDictionary dictionary];
		TGDMTopicsStore()[@(topic.chatId)] = byTopic;
	}
	byTopic[@(topic.identifier)] = topic;
}

@implementation TGClient (DirectMessages)

#pragma mark - channel owner setting

- (void)setChat:(int64_t)chatId
	directMessagesGroupEnabled:(BOOL)enabled
					 starCount:(NSInteger)starCount
					completion:(void (^)(BOOL success))completion {
	[self sendFunction:[[TDSetChatDirectMessagesGroup alloc] initWithChatId:chatId
																  isEnabled:enabled
													   paidMessageStarCount:starCount]
		typedCompletion:^(TDOk *answer, TDError *error) {
			if (completion)
				completion(!error);
		}];
}

#pragma mark - topics

- (void)directMessagesTopicsForChat:(int64_t)chatId
						 completion:(void (^)(NSArray *topics))completion {
	[self sendFunction:[[TDLoadDirectMessagesChatTopics alloc] initWithChatId:chatId limit:100]
		typedCompletion:^(TDOk *answer, TDError *error) {
			if (completion)
				completion([self cachedDirectMessagesTopicsForChat:chatId]);
		}];
}

- (NSArray<TDDirectMessagesChatTopic *> *)cachedDirectMessagesTopicsForChat:(int64_t)chatId {
	NSDictionary *byTopic = TGDMTopicsStore()[@(chatId)];
	if (![byTopic isKindOfClass:NSDictionary.class])
		return @[];
	return [byTopic.allValues sortedArrayUsingComparator:
			^NSComparisonResult(TDDirectMessagesChatTopic *a, TDDirectMessagesChatTopic *b) {
				if (a.order == b.order)
					return NSOrderedSame;
				return a.order > b.order ? NSOrderedAscending : NSOrderedDescending;
			}];
}

- (void)directMessagesTopic:(int64_t)topicId
					 inChat:(int64_t)chatId
				 completion:(void (^)(TDDirectMessagesChatTopic *topic))completion {
	[self sendFunction:[[TDGetDirectMessagesChatTopic alloc] initWithChatId:chatId topicId:topicId]
		typedCompletion:^(TDDirectMessagesChatTopic *topic, TDError *error) {
			if (!completion)
				return;
			if (error || !topic) {
				completion(nil);
				return;
			}
			TGDMStoreTopic(topic);
			completion(topic);
		}];
}

- (void)setDirectMessagesTopicInChat:(int64_t)chatId
							   topic:(int64_t)topicId
					  markedAsUnread:(BOOL)markedAsUnread
						  completion:(void (^)(BOOL success))completion {
	[self sendFunction:[[TDSetDirectMessagesChatTopicIsMarkedAsUnread alloc] initWithChatId:chatId
																					topicId:topicId
																		   isMarkedAsUnread:markedAsUnread]
		typedCompletion:^(TDOk *answer, TDError *error) {
			if (completion)
				completion(!error);
		}];
}

- (void)toggleDirectMessagesTopicInChat:(int64_t)chatId
								  topic:(int64_t)topicId
				  canSendUnpaidMessages:(BOOL)canSendUnpaid
						 refundPayments:(BOOL)refundPayments
							 completion:(void (^)(BOOL success))completion {
	[self sendFunction:[[TDToggleDirectMessagesChatTopicCanSendUnpaidMessages alloc] initWithChatId:chatId
																							topicId:topicId
																			  canSendUnpaidMessages:canSendUnpaid
																					 refundPayments:refundPayments]
		typedCompletion:^(TDOk *answer, TDError *error) {
			if (completion)
				completion(!error);
		}];
}

#pragma mark - sending inside a topic

- (void)sendText:(NSString *)text
				 toChat:(int64_t)chatId
	directMessagesTopic:(int64_t)topicId
				replyTo:(int64_t)replyToId
			  quoteText:(NSString *)quoteText
		  quotePosition:(NSInteger)quotePosition
				options:(NSDictionary *)options
			 completion:(void (^)(NSDictionary *message))completion {
	NSArray *entities = [options[@"entities"] isKindOfClass:NSArray.class]
		? options[@"entities"]
		: nil;
	[self sendFunction:[[TDSendMessage alloc] initWithChatId:chatId
													 topicId:TGTopicMessageTopic(0, topicId, 0, NO)
													 replyTo:TGMessagesReplyTo(replyToId, quoteText,
																 TGWireEntitiesFromFlattened(options[@"quoteEntities"]), quotePosition)
													 options:TGMsgSendOptions(options)
												 replyMarkup:nil
										 inputMessageContent:TGMessagesTextContent(text, entities, YES)]
		typedCompletion:^(TDMessage *result, TDError *error) {
			if (completion)
				completion(error ? nil : result.rawJSON);
		}];
}

#pragma mark - live updates

- (void)handleDirectMessagesTopicUpdate:(NSDictionary *)obj {
	TDDirectMessagesChatTopic *topic = [TDDirectMessagesChatTopic objectWithJSON:obj[@"topic"]];
	if (!topic)
		return;
	TGDMStoreTopic(topic);
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGDirectMessagesChatTopicsUpdatedNotification
					  object:@(topic.chatId)];
}

#pragma mark - account switch

- (void)resetDirectMessagesCachesForAccountSwitch {
	[TGDMTopicsStore() removeAllObjects];
}

@end

NSString *const TGDirectMessagesChatTopicsUpdatedNotification =
	@"TGDirectMessagesChatTopicsUpdatedNotification";

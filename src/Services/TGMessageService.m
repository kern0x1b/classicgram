#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatStore.h"
#import "TGFlattenMessages.h"
#import "TGMessageService.h"
#import "TGMessageTopic.h"
#import "TGMessagesDerivation.h"

@implementation TGMessageService

+ (void)sendText:(NSString *)text
		  toChat:(int64_t)chatId
	  clearDraft:(BOOL)clearDraft
	  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	BOOL isForum = [[TGClient shared] isForumChat:[[TGClient shared] chatForId:chatId]];
	[self sendMessageWithChatId:chatId
						topicId:TGTopicMessageTopic(0, 0, 0, isForum)
						replyTo:TGMessagesReplyTo(0, nil, nil, 0)
						options:TGMsgSendOptions(nil)
					replyMarkup:nil
		   inputMessageContent:TGMessagesTextContent(text, nil, clearDraft)
					completion:completion];
}

+ (void)messageMenuWithChatId:(int64_t)chatId
					messageId:(int64_t)messageId
				   completion:(void (^)(TDMessageProperties *_Nullable properties, TDMessage *_Nullable message, TDAvailableReactions *_Nullable reactions, TDError *_Nullable error))completion {
	[self messagePropertiesWithChatId:chatId
							messageId:messageId
						   completion:^(TDMessageProperties *properties, TDError *propertiesError) {
							   if (propertiesError) {
								   completion(nil, nil, nil, propertiesError);
								   return;
							   }
							   [self messageWithChatId:chatId
											 messageId:messageId
											completion:^(TDMessage *message, TDError *messageError) {
												if (messageError) {
													completion(nil, nil, nil, messageError);
													return;
												}
												[self availableReactionsWithChatId:chatId
																		 messageId:messageId
																		completion:^(TDAvailableReactions *reactions, TDError *reactionsError) {
																			completion(properties, message, reactions, reactionsError);
																		}];
											}];
						   }];
}

@end

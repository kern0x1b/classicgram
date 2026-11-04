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

@end

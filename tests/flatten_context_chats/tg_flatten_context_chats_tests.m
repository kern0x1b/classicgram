#import "tg_flatten_context_chats_tests.h"
#import "TGFlattenContext.h"

#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenContextChatsTestChatMapIsNotCopied(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSMutableDictionary *chats = [NSMutableDictionary dictionaryWithObject:@"chat" forKey:@1];
	TGFlattenContext *context = [TGFlattenContext new];

	context.chatsById = (id)chats;

	TGTestExpectTrue(&outcome, (id)context.chatsById == (id)chats,
		"building a context for one message preview must not copy every chat");

	return outcome;
}

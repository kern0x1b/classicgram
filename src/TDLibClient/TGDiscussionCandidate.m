#import "TGDiscussionCandidate.h"

@implementation TGDiscussionCandidate

+ (instancetype)candidateWithChatId:(int64_t)chatId title:(NSString *)title ineligibility:(TGDiscussionIneligibility)ineligibility {
	TGDiscussionCandidate *candidate = [[TGDiscussionCandidate alloc] init];
	candidate->_chatId = chatId;
	candidate->_title = title ?: @"";
	candidate->_ineligibility = ineligibility;
	return candidate;
}

@end

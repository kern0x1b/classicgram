#import "TGUnreadSummary.h"

@implementation TGUnreadSummary

+ (instancetype)summaryWithChats:(NSInteger)chats
					 unmutedChats:(NSInteger)unmutedChats
						 messages:(NSInteger)messages
				  unmutedMessages:(NSInteger)unmutedMessages {
	TGUnreadSummary *summary = [[TGUnreadSummary alloc] init];
	summary->_chats = chats;
	summary->_unmutedChats = unmutedChats;
	summary->_messages = messages;
	summary->_unmutedMessages = unmutedMessages;
	return summary;
}

- (NSInteger)badgeCountCountingChats:(BOOL)countsChats includingMuted:(BOOL)includesMuted {
	if (countsChats)
		return includesMuted ? self.chats : self.unmutedChats;
	return includesMuted ? self.messages : self.unmutedMessages;
}

@end

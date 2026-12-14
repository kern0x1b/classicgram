#import "TGStoryPeer.h"

@implementation TGStoryPeer

+ (instancetype)peerWithIdentifier:(int64_t)identifier isChat:(BOOL)isChat name:(NSString *)name {
	TGStoryPeer *peer = [[TGStoryPeer alloc] init];
	peer->_identifier = identifier;
	peer->_isChat = isChat;
	peer->_name = name ?: @"";
	return peer;
}

@end

#import "TGStoryPeer.h"
#import "TGStrings.h"

@implementation TGStoryPeer

+ (instancetype)peerWithIdentifier:(int64_t)identifier isChat:(BOOL)isChat name:(NSString *)name {
	TGStoryPeer *peer = [[TGStoryPeer alloc] init];
	peer->_identifier = identifier;
	peer->_isChat = isChat;
	peer->_name = name ?: TGStr_User_DeletedAccount();
	return peer;
}

@end

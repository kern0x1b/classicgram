#import "TGChatComposerState.h"
#import "TDLib.h"

@implementation TGChatComposerState

+ (instancetype)stateWithCanSend:(BOOL)canSend
					   isChannel:(BOOL)isChannel
					 permissions:(TDChatPermissions *)permissions
		slowModeSecondsRemaining:(NSInteger)slowModeSecondsRemaining
						isMember:(BOOL)isMember
					 topicClosed:(BOOL)topicClosed {
	TGChatComposerState *state = [[self alloc] init];
	state->_canPost = canSend;
	state->_channel = isChannel;
	state->_canSendPhotos = permissions.canSendPhotos;
	state->_canSendVideos = permissions.canSendVideos;
	state->_canSendVideoNotes = permissions.canSendVideoNotes;
	state->_canSendVoiceNotes = permissions.canSendVoiceNotes;
	state->_canSendAudios = permissions.canSendAudios;
	state->_canSendDocuments = permissions.canSendDocuments;
	state->_canSendPolls = permissions.canSendPolls;
	state->_canSendOtherMessages = permissions.canSendOtherMessages;
	state->_slowModeSecondsRemaining = slowModeSecondsRemaining;
	state->_slowModeBlocked = slowModeSecondsRemaining > 0;
	state->_topicClosed = topicClosed;
	state->_isMember = isMember;
	return state;
}

@end

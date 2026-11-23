#import "TGPollOptionVoterFields.h"
#import "TGStrings.h"

NSString *TGPollOptionVoterName(id value) {
	return [value isKindOfClass:[NSString class]] ? value : TGStr_Notification_ForwardFromUnknownUser();
}

long long TGPollOptionVoterUserId(id value) {
	return [value longLongValue];
}

long long TGPollOptionVoterChatId(id value) {
	return [value longLongValue];
}

BOOL TGPollOptionVoterIsUser(id value) {
	return [value longLongValue] > 0;
}

BOOL TGPollOptionVoterIsChat(id value) {
	return [value longLongValue] <= 0;
}

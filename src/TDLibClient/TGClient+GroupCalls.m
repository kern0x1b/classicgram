#import "TGClient+ChatState.h"
#import "TGClient+GroupCalls.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGGroupCallInfo.h"
#import "TDGetGroupCall.h"
#import "TDGroupCall.h"

@implementation TGClient (GroupCalls)

- (void)groupCallInfo:(int32_t)groupCallId
		   completion:(void (^ _Nullable)(TGGroupCallInfo * _Nullable info, TDError * _Nullable error))completion {
	if (groupCallId == 0) {
		if (completion)
			completion(nil, nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetGroupCall alloc] initWithGroupCallId:groupCallId]
		typedCompletion:^(TDGroupCall *call, TDError *error) {
			TGClient *strongSelf = weakSelf;
			if (!completion || !strongSelf)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			TGGroupCallInfo *info = [TGGroupCallInfo infoForCall:call
				userNameResolver:^NSString *(int64_t userId) {
					return [strongSelf nameForUserId:userId];
				}
				chatTitleResolver:^NSString *(int64_t chatId) {
					return strongSelf.chatsById[@(chatId)][@"title"];
				}];
			completion(info, nil);
		}];
}

@end

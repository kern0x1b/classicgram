#import "TGStorageService.h"
#import "TDError.h"
#import "TGClient+ChatList.h"

@implementation TGStorageService

+ (void)clearAllDraftMessagesExcludingSecretChats:(BOOL)excludeSecretChats
									   completion:(void (^)(TDError *error))completion {
	TGClient *client = [TGClient shared];
	[client clearAllDraftMessagesExcludingSecretChats:excludeSecretChats
										   completion:completion];
}

@end

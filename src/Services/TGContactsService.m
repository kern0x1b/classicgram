#import "TDLib.h"
#import "TGClient.h"
#import "TDError.h"
#import "TGContactsService.h"
#import "TGClient+Contacts.h"
#import "TGClient+WebLinks.h"

@implementation TGContactsService

+ (void)resolveContactQRCode:(NSString *)payload
				  completion:(void (^)(TDUser *user, BOOL recognizedCode, TDError *error))completion {
	if (!payload.length) {
		if (completion)
			completion(nil, NO, nil);
		return;
	}
	[[TGClient shared] resolveLink:payload completion:^(TDInternalLinkType *link, TDError *error) {
		if (link.kind == TDInternalLinkTypeKindInternalLinkTypeUserToken) {
			NSString *token = ((TDInternalLinkTypeUserToken *)link).token;
			if (!token.length) {
				if (completion)
					completion(nil, NO, nil);
				return;
			}
			[[TGClient shared] userForToken:token completion:^(TDUser *user, TDError *error) {
				if (completion)
					completion(user, YES, error);
			}];
			return;
		}
		if (link.kind == TDInternalLinkTypeKindInternalLinkTypePublicChat) {
			NSString *username = ((TDInternalLinkTypePublicChat *)link).chatUsername;
			if (!username.length) {
				if (completion)
					completion(nil, NO, nil);
				return;
			}
			[[TGClient shared] userForUsername:username completion:^(TDUser *user, TDError *error) {
				if (completion)
					completion(user, YES, error);
			}];
			return;
		}
		if (completion)
			completion(nil, NO, nil);
	}];
}

+ (NSString *)userStatusDidChangeNotificationName {
	return TGUserStatusDidChangeNotification;
}

+ (NSString *)contactsDidChangeNotificationName {
	return TGContactsDidChangeNotification;
}

@end

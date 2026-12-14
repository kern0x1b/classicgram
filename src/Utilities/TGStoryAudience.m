#import "TGStoryAudience.h"

BOOL TGStoryAudienceAllowsExceptions(TGStoryPrivacy privacy) {
	return privacy == TGStoryPrivacyEveryone || privacy == TGStoryPrivacyContacts;
}

NSArray *TGStoryAudienceExceptionsAfterChange(TGStoryPrivacy fromPrivacy,
	TGStoryPrivacy toPrivacy,
	NSArray *userIds) {
	if (!TGStoryAudienceAllowsExceptions(toPrivacy))
		return nil;
	if (!TGStoryAudienceAllowsExceptions(fromPrivacy))
		return nil;
	if (![userIds isKindOfClass:NSArray.class] || userIds.count == 0)
		return nil;
	return userIds;
}

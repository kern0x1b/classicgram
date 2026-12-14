#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGStoryPrivacy) {
	TGStoryPrivacyEveryone,
	TGStoryPrivacyContacts,
	TGStoryPrivacyCloseFriends,
	TGStoryPrivacySelected
};

BOOL TGStoryAudienceAllowsExceptions(TGStoryPrivacy privacy);

NSArray *TGStoryAudienceExceptionsAfterChange(TGStoryPrivacy fromPrivacy,
	TGStoryPrivacy toPrivacy,
	NSArray *userIds);

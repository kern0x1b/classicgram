#import "TGSettingsService.h"
#import "TDLib.h"
#import "TGClient.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGClient+ChatList.h"
#import "TGFlattenChatList.h"
#import "TGClient+Notifications.h"
#import "TGReactionNotificationDraft.h"
#import "TGClient+UserStatus.h"
#import "TGAccountManager.h"
#import "TGAccountInfoService.h"

@implementation TGSettingsService

+ (int)unreadBadgeCountInChats:(NSArray *)chats {
	return (int)[[TGClient shared] unreadBadgeCountForChats:chats
												countsChats:[TGPreferences badgeCountsUnreadChats]
											  includesMuted:[TGPreferences badgeIncludesMuted]];
}

+ (int)totalUnreadBadgeCount {
	NSInteger total = [self unreadBadgeCountInChats:[self chats]];
	total += [self unreadBadgeCountInChats:[self archivedChats]];

	BOOL countChats = [TGPreferences badgeCountsUnreadChats];
	NSInteger currentSlot = [TGAccountManager shared].currentSlot;
	for (NSDictionary *account in [TGAccountManager shared].accounts) {
		if ([account[@"slot"] integerValue] == currentSlot)
			continue;
		NSInteger accountUnread = [account[@"unread"] integerValue];
		total += countChats ? (accountUnread > 0 ? 1 : 0) : accountUnread;
	}

	return total < 0 ? 0 : total;
}

+ (BOOL)hasPendingTermsOfServiceUpdate {
	return [TGClient shared].pendingTermsOfServiceId.length > 0;
}

+ (void)setReactionNotificationsSource:(NSString *)source
						pollVoteSource:(NSString *)pollVoteSource
						   showPreview:(BOOL)showPreview
							completion:(void (^)(BOOL ok))completion {
	[[TGClient shared] updateReactionNotificationSettings:^(TGReactionNotificationDraft *draft) {
		draft.messageSource = [TGReactionNotificationDraft sourceKindForName:source];
		draft.pollVoteSource = [TGReactionNotificationDraft sourceKindForName:pollVoteSource];
		draft.showPreview = showPreview;
	} completion:^(TDError *error) {
		if (completion)
			completion(!error);
	}];
}

+ (NSInteger)notificationMuteForever {
	return kNotificationMuteForever;
}

+ (void)suggestedLanguageWithCompletion:(void (^)(TDText *_Nullable language, TDError *_Nullable error))completion {
	[TGAccountInfoService countryCodeWithCompletion:^(TDText *guessed, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSString *countryCode = guessed.text;
		if (countryCode.length == 0) {
			completion(nil, nil);
			return;
		}
		[self preferredLanguageForCountry:countryCode completion:completion];
	}];
}

+ (void)chatWithUsername:(NSString *)username completion:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))completion {
	[self searchPublicChatWithUsername:username completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(0, nil, error);
			return;
		}
		completion(chat.identifier, chat.title, nil);
	}];
}

@end

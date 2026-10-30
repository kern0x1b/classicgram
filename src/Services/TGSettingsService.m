#import "TGSettingsService.h"
#import "TGClient.h"
#import "TGPreferenceFlags.h"
#import "TGClient+ChatList.h"
#import "TGFlattenChatList.h"
#import "TGClient+Notifications.h"
#import "TGReactionNotificationDraft.h"
#import "TGClient+UserStatus.h"
#import "TGAccountManager.h"

@implementation TGSettingsService

+ (int)unreadBadgeCountInChats:(NSArray *)chats {
	return (int)[[TGClient shared] unreadBadgeCountForChats:chats
												countsChats:[TGPreferenceFlags badgeCountsUnreadChats]
											  includesMuted:[TGPreferenceFlags badgeIncludesMuted]];
}

+ (int)totalUnreadBadgeCount {
	NSInteger total = [self unreadBadgeCountInChats:[self chats]];
	total += [self unreadBadgeCountInChats:[self archivedChats]];

	BOOL countChats = [TGPreferenceFlags badgeCountsUnreadChats];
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
						   showPreview:(BOOL)showPreview {
	[self setReactionNotificationsSource:source
						  pollVoteSource:pollVoteSource
							 showPreview:showPreview
							  completion:nil];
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

+ (NSString *)accentColorCatalogDidChangeNotificationName {
	return TGAccentColorCatalogDidChangeNotification;
}

@end

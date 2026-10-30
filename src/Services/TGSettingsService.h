#import <Foundation/Foundation.h>
#import "TGClient.h"
#import "TGArchiveChatListSettings.h"
#import "TDAutosaveSettingsScope.h"

@class TDError;

@interface TGSettingsService : NSObject
+ (int)unreadBadgeCountInChats:(NSArray *)chats;

+ (int)totalUnreadBadgeCount;

+ (BOOL)hasPendingTermsOfServiceUpdate;

+ (void)setReactionNotificationsSource:(NSString *)source
						pollVoteSource:(NSString *)pollVoteSource
						   showPreview:(BOOL)showPreview;

+ (void)setReactionNotificationsSource:(NSString *)source
						pollVoteSource:(NSString *)pollVoteSource
						   showPreview:(BOOL)showPreview
							completion:(void (^)(BOOL ok))completion;

+ (NSInteger)notificationMuteForever;

+ (NSString *)accentColorCatalogDidChangeNotificationName;

@end

#import "TGSettingsService+Facade.h"

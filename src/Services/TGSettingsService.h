#import <Foundation/Foundation.h>
#import "TGClient.h"
#import "TGArchiveChatListSettings.h"
#import "TDAutosaveSettingsScope.h"

@class TDError;
@class TDText;

@interface TGSettingsService : NSObject
+ (int)unreadBadgeCountInChats:(NSArray *)chats;

+ (void)suggestedLanguageWithCompletion:(void (^)(TDText *_Nullable language, TDError *_Nullable error))completion;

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

@end

#import "TGSettingsService+Facade.h"

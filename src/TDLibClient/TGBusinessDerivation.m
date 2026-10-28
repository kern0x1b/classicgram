#import "TGBusinessDerivation.h"
#import "TGFlattenValues.h"
#import "TDBusinessAwayMessageSchedule.h"
#import "TDBusinessAwayMessageScheduleAlways.h"
#import "TDBusinessAwayMessageScheduleCustom.h"
#import "TDBusinessAwayMessageScheduleOutsideOfOpeningHours.h"
#import "TDBusinessAwayMessageSettings.h"
#import "TDBusinessBotRights.h"
#import "TDBusinessConnectedBot.h"
#import "TDBusinessGreetingMessageSettings.h"
#import "TDBusinessLocation.h"
#import "TDBusinessOpeningHours.h"
#import "TDBusinessOpeningHoursInterval.h"
#import "TDBusinessRecipients.h"
#import "TDInputBusinessStartPage.h"
#import "TDInputFile.h"
#import "TDInputFileId.h"
#import "TDInputFileRemote.h"
#import "TDLocation.h"

TDBusinessRecipients *TGBusinessRecipientsInput(NSDictionary *recipients) {
	if (!recipients)
		return nil;
	return [[TDBusinessRecipients alloc] initWithChatIds:recipients[@"chatIds"]
										excludedChatIds:recipients[@"excludedChatIds"]
									  selectExistingChats:TGFlattenBool(recipients[@"existingChats"])
										selectNewChats:TGFlattenBool(recipients[@"newChats"])
										selectContacts:TGFlattenBool(recipients[@"contacts"])
									 selectNonContacts:TGFlattenBool(recipients[@"nonContacts"])
										excludeSelected:TGFlattenBool(recipients[@"excludeSelected"])];
}

TDBusinessBotRights *TGBusinessRightsInput(NSDictionary *rights) {
	if (!rights)
		return nil;
	return [[TDBusinessBotRights alloc] initWithCanReply:TGFlattenBool(rights[@"canReply"])
										 canReadMessages:TGFlattenBool(rights[@"canReadMessages"])
								   canDeleteSentMessages:TGFlattenBool(rights[@"canDeleteSentMessages"])
									canDeleteAllMessages:TGFlattenBool(rights[@"canDeleteAllMessages"])
											 canEditName:TGFlattenBool(rights[@"canEditName"])
											  canEditBio:TGFlattenBool(rights[@"canEditBio"])
									 canEditProfilePhoto:TGFlattenBool(rights[@"canEditProfilePhoto"])
										 canEditUsername:TGFlattenBool(rights[@"canEditUsername"])
									canViewGiftsAndStars:TGFlattenBool(rights[@"canViewGiftsAndStars"])
											canSellGifts:TGFlattenBool(rights[@"canSellGifts"])
								   canChangeGiftSettings:TGFlattenBool(rights[@"canChangeGiftSettings"])
							 canTransferAndUpgradeGifts:TGFlattenBool(rights[@"canTransferAndUpgradeGifts"])
									   canTransferStars:TGFlattenBool(rights[@"canTransferStars"])
									   canManageStories:TGFlattenBool(rights[@"canManageStories"])];
}

TDBusinessAwayMessageSchedule *TGBusinessAwayScheduleInput(NSDictionary *settings) {
	NSString *scheduleType = TGFlattenStringOf(settings[@"schedule"]);
	if ([scheduleType isEqualToString:@"always"])
		return [[TDBusinessAwayMessageScheduleAlways alloc] init];
	if ([scheduleType isEqualToString:@"outsideHours"])
		return [[TDBusinessAwayMessageScheduleOutsideOfOpeningHours alloc] init];
	if ([scheduleType isEqualToString:@"custom"])
		return [[TDBusinessAwayMessageScheduleCustom alloc] initWithStartDate:(int32_t)TGFlattenLongLong(settings[@"startDate"])
																		endDate:(int32_t)TGFlattenLongLong(settings[@"endDate"])];
	return nil;
}

TDBusinessOpeningHours *TGBusinessOpeningHoursInput(NSString *timeZoneId, NSArray *days) {
	NSMutableArray *intervals = [NSMutableArray array];
	NSInteger day = 0;
	for (id entry in days) {
		NSDictionary *slot = TGFlattenDictOf(entry);
		if (slot && TGFlattenBool(slot[@"open"])) {
			NSInteger start = day * 24 * 60 + TGFlattenInteger(slot[@"startMinute"]);
			NSInteger end = day * 24 * 60 + TGFlattenInteger(slot[@"endMinute"]);
			if (end > start)
				[intervals addObject:[[TDBusinessOpeningHoursInterval alloc] initWithStartMinute:(int32_t)start
																					   endMinute:(int32_t)end]];
		}
		day++;
	}
	if (!intervals.count)
		return nil;
	return [[TDBusinessOpeningHours alloc] initWithTimeZoneId:timeZoneId openingHours:intervals];
}

TDInputFile *TGBusinessStartPageStickerInput(NSDictionary *sticker) {
	long long pickedFileId = TGFlattenLongLong(sticker[@"fileId"]);
	if (pickedFileId != 0)
		return [[TDInputFileId alloc] initWithIdentifier:(int32_t)pickedFileId];
	NSDictionary *file = TGFlattenDictOf(sticker[@"sticker"]);
	NSString *remoteId = TGFlattenStringOf(TGFlattenDictOf(file[@"remote"])[@"id"]);
	if (!remoteId.length)
		return nil;
	return [[TDInputFileRemote alloc] initWithIdentifier:remoteId];
}

TDInputBusinessStartPage *TGBusinessStartPageInput(NSString *title, NSString *message, NSDictionary *sticker) {
	if (!title.length && !message.length)
		return nil;
	return [[TDInputBusinessStartPage alloc] initWithTitle:title
												   message:message
												   sticker:TGBusinessStartPageStickerInput(sticker)];
}

TDBusinessLocation *TGBusinessLocationInput(NSString *address, double latitude, double longitude, BOOL hasPoint) {
	if (!address.length)
		return nil;
	TDLocation *point = hasPoint ? [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:0] : nil;
	return [[TDBusinessLocation alloc] initWithLocation:point address:address];
}

TDBusinessGreetingMessageSettings *TGBusinessGreetingInput(NSDictionary *settings) {
	if (!settings)
		return nil;
	return [[TDBusinessGreetingMessageSettings alloc] initWithShortcutId:(int32_t)TGFlattenInteger(settings[@"shortcutId"])
															  recipients:TGBusinessRecipientsInput(TGFlattenDictOf(settings[@"recipients"]))
														  inactivityDays:(int32_t)TGFlattenInteger(settings[@"inactivityDays"])];
}

TDBusinessAwayMessageSettings *TGBusinessAwayInput(NSDictionary *settings) {
	if (!settings)
		return nil;
	TDBusinessAwayMessageSchedule *schedule = TGBusinessAwayScheduleInput(settings);
	if (!schedule)
		return nil;
	return [[TDBusinessAwayMessageSettings alloc] initWithShortcutId:(int32_t)TGFlattenInteger(settings[@"shortcutId"])
														  recipients:TGBusinessRecipientsInput(TGFlattenDictOf(settings[@"recipients"]))
															schedule:schedule
														 offlineOnly:TGFlattenBool(settings[@"offlineOnly"])];
}

TDBusinessConnectedBot *TGBusinessConnectedBotInput(int64_t botUserId, NSDictionary *recipients, NSDictionary *rights) {
	return [[TDBusinessConnectedBot alloc] initWithBotUserId:botUserId
												  recipients:TGBusinessRecipientsInput(recipients)
													  rights:TGBusinessRightsInput(rights)];
}

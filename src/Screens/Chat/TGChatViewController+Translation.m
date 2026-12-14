#import "TGChatViewController.h"
#import "TGFriendlyError.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGChatViewControllerInternal.h"
#import "TGTranslationResponseStaleness.h"
#import "TGTranslationLanguageCode.h"
#import "TGClient.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGMessageService.h"
#import "TGSettingsService.h"
#import "TGClient+ChatState.h"
#import "TGClient+Messages.h"
#import "TGClient+Network.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGRichText.h"
#import "TGTheme.h"
#import "TGSnackbar.h"
#import "TGActionSheet.h"
#import "TGPopupMenu.h"
#import "TGForwardPicker.h"
#import "TGClient+MessageContent.h"
#import "TGReactionPickerView.h"
#import "TGMessageActionsSheet.h"
#import "TGTextSelectionOverlay.h"
#import "TGStickerCatalogService.h"
#import "TGClient+Notifications.h"
#import "TGClient+SecretChats.h"
#import "TGClient+Groups.h"
#import "TGClient+Premium.h"
#import "TGQuotePickerViewController.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import <MediaPlayer/MediaPlayer.h>
#import "TGLazyFramework.h"
#import "TGClient+Translation.h"
#import "TGClient+AiWriting.h"
#import "TGAssetPicker.h"
#import "TGSeenByViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+TDSenders.h"
#import "TGForwardChunking.h"
#import "TGContactsService.h"
#import "TGProfileService.h"
#import "TGChatService.h"

@implementation TGChatViewController (Translation)

- (void)translateMessage:(int64_t)messageId {
	NSNumber *key = @(messageId);
	if (self.translations[key]) {
		[self.translations removeObjectForKey:key];
		[self.translationEntities removeObjectForKey:key];
		[self tg_invalidateLayoutForMessageId:messageId];
		[self.table reloadData];
		return;
	}
	if (self.translationsPending[key])
		return;

	NSString *preferred = [[NSLocale preferredLanguages] firstObject];
	NSString *language = TGTranslationLanguageCodeForLocaleIdentifier(preferred);
	if (!language.length) {
		[self showAlertTitle:@"" message:TGStr_Login_UnknownError()];
		return;
	}
	NSNumber *generation = @(++self.translationRequestGeneration);
	self.translationsPending[key] = generation;
	__weak typeof(self) weakSelf = self;
	[TGMessageService translateMessage:messageId
								 inChat:self.chatId
							 toLanguage:language
								   tone:nil
							 completion:^(NSString *text, NSArray *entities, NSString *errorMessage) {
								 TGChatViewController *strongSelf = weakSelf;
								 if (!strongSelf || TGTranslationResponseIsStale(strongSelf.translationsPending, key, generation))
									 return;
								 [strongSelf.translationsPending removeObjectForKey:key];
								 if (!text.length) {
									 if ([strongSelf aiPremiumRequiredFor:errorMessage])
										 [strongSelf showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
													message:TGStr_TextProcessing_LimitToast_Text()];
									 else
										 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotTranslateMessage()];
									 return;
								 }
								 strongSelf.translations[key] = text;
								 if (entities.count)
									 strongSelf.translationEntities[key] = entities;
								 else
									 [strongSelf.translationEntities removeObjectForKey:key];
								 [strongSelf tg_invalidateLayoutForMessageId:messageId];
								 [strongSelf.table reloadData];
							 }];
}

- (void)autoTranslateMessagesIfNeeded:(NSArray *)messages {
	if (!self.chatId || ![TGProfileService isChatTranslatable:self.chatId])
		return;

	for (TGMessagePresentation *m in messages) {
		if (!m.flat)
			continue;
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId || !messageId.longLongValue)
			continue;
		if (self.translations[messageId] || self.translationsPending[messageId])
			continue;
		if (![self originalTextOf:m].length)
			continue;

		if (!self.autoTranslatedMessageIds)
			self.autoTranslatedMessageIds = [NSMutableSet set];
		[self.autoTranslatedMessageIds addObject:messageId];
		[self translateMessage:messageId.longLongValue];
	}
}

- (void)revertAutoTranslatedMessages {
	if (!self.autoTranslatedMessageIds.count)
		return;

	NSSet *reverting = [self.autoTranslatedMessageIds copy];
	[self.autoTranslatedMessageIds removeAllObjects];
	for (NSNumber *messageId in reverting) {
		if (!self.translations[messageId])
			continue;
		[self.translations removeObjectForKey:messageId];
		[self.translationEntities removeObjectForKey:messageId];
		[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
	[self.table reloadData];
}

@end

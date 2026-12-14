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

@implementation TGChatViewController (Transcription)

- (BOOL)messageCanBeTranscribed:(TGMessagePresentation *)m {
	NSString *kind = [m.kind isKindOfClass:NSString.class] ? m.kind : nil;
	if (![kind isEqualToString:@"messageVoiceNote"] && ![kind isEqualToString:@"messageVideoNote"])
		return NO;
	return ![self messageBurnsOnOpening:m];
}

- (NSString *)transcriptFor:(TGMessagePresentation *)m {
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (!messageId)
		return nil;
	NSString *text = self.transcripts[messageId];
	return [text isKindOfClass:NSString.class] && text.length ? text : nil;
}

- (void)transcribeMessage:(int64_t)messageId {
	NSNumber *key = @(messageId);
	if (self.transcripts[key]) {
		[self.transcriptsPending removeObject:key];
		[self.transcripts removeObjectForKey:key];
		[self tg_invalidateLayoutForMessageId:messageId];
		[self.table reloadData];
		return;
	}
	if ([self.transcriptsPending containsObject:key])
		return;

	TDSpeechRecognitionResult *syncedTranscript = nil;
	for (TGMessagePresentation *m in self.messages) {
		if (m.message.identifier != messageId)
			continue;
		syncedTranscript = TGTranscriptOfMessage(m.message);
		break;
	}
	if (syncedTranscript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultText) {
		NSString *text = TGTranscriptText(syncedTranscript);
		self.transcripts[key] = text.length ? text : TGStr_Message_AudioTranscription_ErrorEmpty();
		[self tg_invalidateLayoutForMessageId:messageId];
		[self.table reloadData];
		return;
	}

	[self.transcriptsPending addObject:key];
	self.transcripts[key] = TGStr_Chat_InProgress();
	[self tg_invalidateLayoutForMessageId:messageId];
	[self.table reloadData];

	__weak typeof(self) weakSelf = self;
	[TGMessageService recognizeSpeechWithChatId:self.chatId messageId:messageId completion:^(__unused TDOk *ok, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf.transcriptsPending removeObject:key];
			[strongSelf.transcripts removeObjectForKey:key];
			[strongSelf tg_invalidateLayoutForMessageId:messageId];
			[strongSelf.table reloadData];
			[strongSelf showTranscriptionFailureAlertFor:error.message];
			return;
		}
		[strongSelf scheduleTranscriptFallbackCheckForMessage:messageId];
	}];
}

- (void)scheduleTranscriptFallbackCheckForMessage:(int64_t)messageId {
	NSNumber *key = @(messageId);
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kTranscriptFallbackDelay * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || ![strongSelf.transcriptsPending containsObject:key])
				return;

			[TGMessageService speechTranscriptForMessage:messageId
										inChat:strongSelf.chatId
									completion:^(TDSpeechRecognitionResult *transcript) {
										TGChatViewController *innerSelf = weakSelf;
										if (!innerSelf || ![innerSelf.transcriptsPending containsObject:key])
											return;

										if (transcript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultText) {
											NSString *text = TGTranscriptText(transcript);
											[innerSelf.transcriptsPending removeObject:key];
											innerSelf.transcripts[key] = text.length ? text : TGStr_Message_AudioTranscription_ErrorEmpty();
											[innerSelf tg_invalidateLayoutForMessageId:messageId];
											[innerSelf.table reloadData];
											return;
										}
										if (transcript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultError) {
											NSString *reason = TGTranscriptErrorText(transcript);
											[innerSelf.transcriptsPending removeObject:key];
											[innerSelf.transcripts removeObjectForKey:key];
											[innerSelf tg_invalidateLayoutForMessageId:messageId];
											[innerSelf.table reloadData];
											[innerSelf showTranscriptionFailureAlertFor:reason];
											return;
										}
									}];
		});
}

- (BOOL)transcriptionUpsellRequiredFor:(NSString *)errorMessage {
	if (!errorMessage.length)
		return NO;
	if ([self aiPremiumRequiredFor:errorMessage])
		return YES;
	return [errorMessage rangeOfString:@"Too Many Requests" options:NSCaseInsensitiveSearch].location != NSNotFound;
}

- (void)showTranscriptionFailureAlertFor:(NSString *)errorMessage {
	if ([self transcriptionUpsellRequiredFor:errorMessage]) {
		[self showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
					  message:TGStr_TextProcessing_LimitToast_Text()];
		return;
	}
	NSString *fallback = TGStr_Message_AudioTranscription_ErrorEmpty();
	[self showAlertTitle:@"" message:TGFriendlyErrorText(errorMessage, fallback)];
}

@end

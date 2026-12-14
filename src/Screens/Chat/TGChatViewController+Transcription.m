#import "TDLib.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGAssetPicker.h"
#import "TGChatService.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient+AiWriting.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+Groups.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Messages.h"
#import "TGClient+Network.h"
#import "TGClient+Notifications.h"
#import "TGClient+Premium.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Translation.h"
#import "TGClient.h"
#import "TGContactsService.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGForwardChunking.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGImageStaging.h"
#import "TGLazyFramework.h"
#import "TGLiveLocationExpiry.h"
#import "TGLiveLocationFix.h"
#import "TGLocalization.h"
#import "TGMediaSendPreviewViewController.h"
#import "TGMessageActionsSheet.h"
#import "TGMessageMedia.h"
#import "TGMessageModel.h"
#import "TGMessageService.h"
#import "TGNetworkDerivation.h"
#import "TGPopupMenu.h"
#import "TGProfileService.h"
#import "TGQuotePickerViewController.h"
#import "TGReactionPickerView.h"
#import "TGRichText.h"
#import "TGSeenByViewController.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStickerCatalogService.h"
#import "TGStrings.h"
#import "TGTextSelectionOverlay.h"
#import "TGTheme.h"
#import "TGTranslationLanguageCode.h"
#import "TGTranslationResponseStaleness.h"
#import <AssetsLibrary/AssetsLibrary.h>
#import <MediaPlayer/MediaPlayer.h>
#import <MobileCoreServices/MobileCoreServices.h>
#import <float.h>

static const NSTimeInterval kTranscriptFallbackDelay = 30.0;

@implementation TGChatViewController (Transcription)
- (BOOL)messageCanBeTranscribed:(TGMessagePresentation *)m {
	if (m.kind != TDMessageContentKindMessageVoiceNote && m.kind != TDMessageContentKindMessageVideoNote)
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

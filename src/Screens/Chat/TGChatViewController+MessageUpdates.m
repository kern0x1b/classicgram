#import "TGClient+ChatManagement.h"
#import "TGNotificationCatalog.h"
#import "TGPollUpdateMerge.h"
#import "TGChatViewController.h"
#import "TDMessageEffect.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLinkPreviewView.h"
#import "TGFileStatusView.h"
#import "TGReplySwipeRecognizer.h"
#import "TGMessageInfoViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGMessageModel.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGChatInputTextView.h"
#import "TGChatMessageLayout.h"
#import "TGChatLayoutBridge.h"
#import "TGChatPresenter.h"
#import "TGChatLayoutContext.h"
#import "TGMessageLayoutBuilder+Private.h"
#import "TGMessageItem.h"
#import "TGMessageItemBuilder.h"
#import "TGMessageItemResolvedInputs.h"
#import "TGChatComposerState.h"
#import "TGLiveLocationService.h"
#import "TGReactionChips.h"
#import "TGChatUpgradeMarkerFilter.h"
#import "TGMessageIndex.h"
#import "TGClient+Notifications.h"
#import "TGClient.h"
#import "TGClient+UserStatus.h"
#import "TGClient+SavedMessages.h"
#import "AppDelegate.h"
#import "TGTheme.h"
#import "TGPreferenceFlags.h"
#import "TGIcons.h"
#import "TGForwardPicker.h"
#import "TGVoiceRecorder.h"
#import "TGPollComposerViewController.h"
#import "TGMosaicLayout.h"
#import "TGEmoji.h"
#import "TGRichText.h"
#import "TGCustomEmojiCache.h"
#import "TGLazyFramework.h"
#import "TGDiskCache.h"
#import "TGByteFormat.h"
#import <AddressBookUI/AddressBookUI.h>
#import <CoreLocation/CoreLocation.h>
#import <AssetsLibrary/AssetsLibrary.h>
#import <MobileCoreServices/MobileCoreServices.h>
#import <QuartzCore/QuartzCore.h>
#import <MediaPlayer/MediaPlayer.h>
#import <AVFoundation/AVFoundation.h>
#import <EventKit/EventKit.h>
#import <EventKitUI/EventKitUI.h>
#import "TGVoiceDecoder.h"
#import "TGMusicPlayer.h"
#import "TGAudioMetadata.h"
#import "UIImage+WebP.h"
#import "TGLottieView.h"
#import "UIView+SafeTint.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGReactionPickerView.h"
#import "TGMessageActionsSheet.h"
#import "TGTextSelectionOverlay.h"
#import "TGStickerPanelView.h"
#import "TGQuickReplyListViewController.h"
#import "TGStickerSuggestionStrip.h"
#import "TGClient+Messages.h"
#import "TGMessageService.h"
#import "TGClient+Reactions.h"
#import "TGQuotePickerViewController.h"
#import "TGScheduledMessagesViewController.h"
#import "TGAssetPicker.h"
#import <ImageIO/ImageIO.h>
#import "TGImageDecode.h"
#import <UIKit/UIGestureRecognizerSubclass.h>
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGDayCalendarView.h"
#import "TGPlateMetrics.h"
#import "TGImageRender.h"
#import "TGSettingsService.h"
#import "TGChatService.h"

static void TGApplyIncomingTranscript(NSMutableDictionary *transcripts,
	NSMutableSet *transcriptsPending, NSNumber *messageId, TGMessagePresentation *message) {
	TDSpeechRecognitionResult *transcript = TGTranscriptOfMessage(message.message);
	if (transcript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultText) {
		NSString *text = TGTranscriptText(transcript);
		transcripts[messageId] = text.length ? text : TGStr_Message_AudioTranscription_ErrorEmpty();
		[transcriptsPending removeObject:messageId];
		return;
	}
	if (transcript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultPending) {
		NSString *partial = TGTranscriptText(transcript);
		if (partial.length && ![transcripts[messageId] isEqualToString:partial])
			transcripts[messageId] = partial;
		return;
	}
	[transcripts removeObjectForKey:messageId];
}

@implementation TGChatViewController (MessageUpdates)

- (void)installMessageHandler {
	if (self.messageObserverToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.messageObserverToken = [TGMessageDidChange
		observeOnMainQueue:^(TGMessageDidChangePayload *payload) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || payload.chatId != strongSelf.chatId)
			return;
		TGMessagePresentation *message = payload.message;
		int64_t deletedId = payload.deletedId ? [payload.deletedId longLongValue] : 0;

		if (message && message.message.schedulingState)
			return;

		if (message && TGMessageIsChatUpgradeMarker(message))
			return;

		if (strongSelf.chatSearchBar) {
			NSArray *before = strongSelf.messagesBeforeSearch;
			NSMutableArray *behind = before ? [before mutableCopy] : [NSMutableArray array];
			if (deletedId != 0) {
				NSUInteger staleIndex = [behind indexOfObjectPassingTest:
						^BOOL(TGMessagePresentation *candidate, NSUInteger idx, BOOL *stop) {
							return candidate.message.identifier == deletedId;
						}];
				if (staleIndex != NSNotFound)
					[behind removeObjectAtIndex:staleIndex];
			}
			if (message) {
				NSNumber *newId = message.message.identifier ? @(message.message.identifier) : nil;
				NSUInteger existingIndex = newId ? [behind indexOfObjectPassingTest:
						^BOOL(TGMessagePresentation *candidate, NSUInteger idx, BOOL *stop) {
					return candidate.message.identifier == newId.longLongValue;
				}] : NSNotFound;
				if (existingIndex != NSNotFound)
					[behind replaceObjectAtIndex:existingIndex withObject:message];
				else
					[behind addObject:message];
			}
			strongSelf.messagesBeforeSearch = behind;
			return;
		}

		if (message) {
			NSNumber *newId = message.message.identifier ? @(message.message.identifier) : nil;
			if (deletedId && newId) {
				[[TGLiveLocationService shared] replaceMessageIdInChat:strongSelf.chatId
														  oldMessageId:deletedId
														  newMessageId:newId.longLongValue];
				[strongSelf.sendStates removeObjectForKey:@(deletedId)];
				[strongSelf.sendStatesRequested removeObject:@(deletedId)];
				[strongSelf.sendStates removeObjectForKey:newId];
				[strongSelf.sendStatesRequested removeObject:newId];
				NSMutableArray<TGMessagePresentation *> *swapped = [strongSelf.messages mutableCopy];
				BOOL found = NO;
				for (NSInteger i = 0; i < swapped.count; i++) {
					if (swapped[i].message.identifier != deletedId)
						continue;
					[swapped replaceObjectAtIndex:i withObject:message];
					found = YES;
					break;
				}
				if (found) {
					strongSelf.messages = swapped;
					[strongSelf.translations removeObjectForKey:newId];
					[strongSelf.translationEntities removeObjectForKey:newId];
					[strongSelf.translationsPending removeObjectForKey:newId];
					[strongSelf.aiSummaries removeObjectForKey:newId];
					TGApplyIncomingTranscript(strongSelf.transcripts, strongSelf.transcriptsPending, newId, message);
					[strongSelf.pollVotesInFlight removeObject:newId];
					[strongSelf.pollPendingSelections removeObjectForKey:newId];
					[strongSelf invalidateMapCacheForMessage:message];
					[strongSelf invalidateLinkPreviewForMessage:message];
					[strongSelf fetchMissingImages];
					NSArray *swappedChips = message.reactionChips;
					if (swappedChips.count) {
						strongSelf.reactionChips[newId] = swappedChips;
						[strongSelf.chipsRowSizes removeObjectForKey:newId];
						[strongSelf.reactionChipsRequested addObject:newId];
					} else if (!message.reactions.length) {
						[strongSelf.reactionChips removeObjectForKey:newId];
						[strongSelf.chipsRowSizes removeObjectForKey:newId];
						[strongSelf.reactionChipsRequested removeObject:newId];
					}
					[strongSelf tg_invalidateLayoutForMessageId:newId.longLongValue];
					[strongSelf refreshLiveLocationCountdownWatch];
					[strongSelf.table reloadData];
					return;
				}

				if ([newId longLongValue] == deletedId)
					return;
			}
			NSArray *liveChips = message.reactionChips;
			if (newId && liveChips.count) {
				strongSelf.reactionChips[newId] = liveChips;
				[strongSelf.chipsRowSizes removeObjectForKey:newId];
				[strongSelf.reactionChipsRequested addObject:newId];
			}

			if (newId) {
				NSMutableArray<TGMessagePresentation *> *replaced = [strongSelf.messages mutableCopy];
				NSUInteger existingIndex = TGIndexOfMessageWithId(replaced, newId.longLongValue);
				if (existingIndex != NSNotFound) {
					[replaced replaceObjectAtIndex:existingIndex withObject:message];
					strongSelf.messages = replaced;
					[strongSelf.translations removeObjectForKey:newId];
					[strongSelf.translationEntities removeObjectForKey:newId];
					[strongSelf.translationsPending removeObjectForKey:newId];
					[strongSelf.aiSummaries removeObjectForKey:newId];
					TGApplyIncomingTranscript(strongSelf.transcripts, strongSelf.transcriptsPending, newId, message);
					[strongSelf.pollVotesInFlight removeObject:newId];
					[strongSelf.pollPendingSelections removeObjectForKey:newId];
					[strongSelf invalidateMapCacheForMessage:message];
					[strongSelf invalidateLinkPreviewForMessage:message];
					[strongSelf fetchMissingImages];
					[strongSelf refreshEditedPinnedMessage:message];
					[strongSelf tg_invalidateLayoutForMessageId:newId.longLongValue];
					[strongSelf refreshLiveLocationCountdownWatch];
					[strongSelf.table reloadData];
					return;
				}
			}
			if (strongSelf.savedTopicId != 0)
				return;
			if ([strongSelf historyStopsShortOfTheNewest]) {
				if (message.message.isOutgoing)
					[strongSelf loadNewestHistoryAndShowIt];
				else
					[strongSelf updateScrollDownButton];
				return;
			}
			BOOL follow = message.message.isOutgoing || [strongSelf historyIsAtBottom];
			NSMutableArray<TGMessagePresentation *> *next = [strongSelf.messages mutableCopy];
			[next addObject:message];
			strongSelf.messages = next;
			[strongSelf warmMinithumbnailsFor:@[ message ]];
			[strongSelf refreshLiveLocationCountdownWatch];
			[strongSelf setNeedsTableReloadFollowingBottom:follow];
			[strongSelf updateEmptyState];
			[strongSelf setNeedsFetchMissingImages];
			[strongSelf fetchMissingQuotes];
			if (newId && follow)
				[TGMessageService markMessagesReadWithChatId:strongSelf.chatId messageIds:@[ newId ] source:nil];
			if (follow && !message.message.isOutgoing) {
				int64_t effectId = message.effectId;
				if (effectId) {
					__weak typeof(strongSelf) weakMe = strongSelf;
					[TGMessageService messageEffect:effectId completion:^(TDMessageEffect *effect) {
						TGChatViewController *inner = weakMe;
						NSString *emoji = TGReactionEmojiOfMessageEffect(effect);
						if (inner && emoji.length)
							[inner playEffectBurstWithEmoji:emoji];
					}];
				}
			}
			return;
		}
		if (deletedId) {
			[strongSelf purgeDeletedPinnedMessageId:deletedId];
			NSMutableArray *left = [NSMutableArray arrayWithCapacity:strongSelf.messages.count];
			for (TGMessagePresentation *existing in strongSelf.messages)
				if (existing.message.identifier != deletedId)
					[left addObject:existing];
			if (left.count == strongSelf.messages.count)
				return;
			strongSelf.messages = left;
			[strongSelf.table reloadData];
			[strongSelf updateEmptyState];
			[strongSelf fetchMissingImages];
			return;
		}
		[strongSelf reload];
	}];
}

@end

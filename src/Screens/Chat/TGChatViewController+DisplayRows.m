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
#import "TGMosaicTileView.h"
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
#import "TGLiveLocationMessageIdRemap.h"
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

@implementation TGChatViewController (DisplayRows)

- (void)setMessages:(NSArray *)messages {
	_messages = messages;
	[self.mosaics removeAllObjects];
	[self.tileSizes removeAllObjects];

	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:messages.count];
	NSMutableDictionary *albums = [NSMutableDictionary dictionary];
	NSMutableDictionary *rowById = [NSMutableDictionary dictionary];

	NSInteger index = 0;
	while (index < messages.count) {
		TGMessagePresentation *head = messages[index];
		NSInteger run = 1;
		if ([self messageCanTile:head]) {
			NSString *album = head.albumId;
			while (index + run < messages.count && run < kMosaicMaxItems) {
				TGMessagePresentation *next = messages[index + run];
				if (![self messageCanTile:next] ||
					![next.albumId isEqualToString:album] ||
					next.message.isOutgoing != head.message.isOutgoing)
					break;
				run++;
			}
		}

		NSNumber *row = @(rows.count);
		[rows addObject:@(index)];
		if (run > 1) {
			NSArray *members = [messages subarrayWithRange:NSMakeRange(index, run)];
			albums[row] = members;
			for (TGMessagePresentation *member in members)
				if ([member.messageId isKindOfClass:NSNumber.class])
					rowById[member.messageId] = row;
		} else if ([head.messageId isKindOfClass:NSNumber.class]) {
			rowById[head.messageId] = row;
		}
		index += run;
	}

	self.displayRows = rows;
	self.albumsByRow = albums;
	self.rowByMessageId = rowById;

	if (_stableMessageEntries) {
		for (NSNumber *staleId in [_stableMessageEntries.allKeys copy])
			if (!rowById[staleId])
				[_stableMessageEntries removeObjectForKey:staleId];
	}

	[self tg_rebuildLayoutBridgeItems];
	[self autoTranslateMessagesIfNeeded:messages];
}

@end

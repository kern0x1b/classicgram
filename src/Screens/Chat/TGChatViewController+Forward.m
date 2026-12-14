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

@implementation TGChatViewController (Forward)
- (void)showForwardOptions {
	NSString *title = (self.forwardIds.count > 1)
		? TGStr_Conversation_ForwardOptions_ForwardTitle((NSInteger)self.forwardIds.count)
		: TGStr_Conversation_ForwardOptions_ForwardTitleSingle();
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_ForwardTitle() handler:^{
		[weakSelf forwardWithCopy:NO removeCaptions:NO];
	}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_ForwardOptions_HideSendersName() handler:^{
		[weakSelf forwardWithCopy:YES removeCaptions:NO];
	}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_ForwardOptions_HideCaption() handler:^{
		[weakSelf forwardWithCopy:YES removeCaptions:YES];
	}]];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:nil target:nil];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)forwardWithCopy:(BOOL)asCopy removeCaptions:(BOOL)removeCaptions {
	NSArray *ids = self.forwardIds.count ? [self.forwardIds copy]
										 : (self.forwardMessageId ? @[ @(self.forwardMessageId) ] : nil);
	if (!ids.count)
		return;
	NSArray *sortedIds = [ids sortedArrayUsingSelector:@selector(compare:)];
	NSArray *idChunks = TGChunkedForwardMessageIds(sortedIds, TGForwardMessagesMaxChunkSize);
	NSUInteger requestedPerTarget = sortedIds.count;
	BOOL silent = self.sendSilently;

	TGForwardPicker *picker = [[TGForwardPicker alloc] init];
	picker.allowsMultiplePicks = YES;
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(NSArray *chatIds) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !chatIds.count)
			return;

		NSMutableArray *problemTargets = [NSMutableArray array];
		__block NSUInteger pendingTargets = chatIds.count;
		void (^reportResults)(void) = ^{
			TGChatViewController *innerSelf = weakSelf;
			if (innerSelf)
				[innerSelf reportForwardProblems:problemTargets requestedPerTarget:requestedPerTarget];
		};

		for (NSNumber *targetChatId in chatIds) {
			int64_t toChatId = [targetChatId longLongValue];
			[strongSelf forwardChunks:idChunks
							  atIndex:0
							   toChat:toChatId
							   asCopy:asCopy
					   removeCaptions:removeCaptions
							   silent:silent
							forwarded:0
						   completion:^(NSUInteger totalForwarded) {
							   if (totalForwarded < requestedPerTarget)
								   [problemTargets addObject:@{
									   @"chatId" : @(toChatId),
									   @"forwarded" : @(totalForwarded),
								   }];
							   if (--pendingTargets == 0)
								   reportResults();
						   }];
		}
		strongSelf.forwardIds = nil;
		strongSelf.forwardMessageId = 0;
		if (strongSelf.selecting)
			[strongSelf endSelection];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)forwardChunks:(NSArray *)idChunks
			  atIndex:(NSUInteger)chunkIndex
			   toChat:(int64_t)toChatId
			   asCopy:(BOOL)asCopy
	   removeCaptions:(BOOL)removeCaptions
			   silent:(BOOL)silent
			forwarded:(NSUInteger)forwardedSoFar
		   completion:(void (^)(NSUInteger))completion {
	if (chunkIndex >= idChunks.count) {
		if (completion)
			completion(forwardedSoFar);
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGMessageService forwardMessages:idChunks[chunkIndex]
							  fromChat:self.chatId
								toChat:toChatId
								thread:0
								asCopy:asCopy
						removeCaptions:removeCaptions
								silent:silent
							completion:^(TDMessages *forwarded, TDError *error) {
								TGChatViewController *strongSelf = weakSelf;
								if (!strongSelf)
									return;
								NSUInteger forwardedNow = error ? 0 : forwarded.messages.count;
								[strongSelf forwardChunks:idChunks
												  atIndex:chunkIndex + 1
												   toChat:toChatId
												   asCopy:asCopy
										   removeCaptions:removeCaptions
												   silent:silent
												forwarded:forwardedSoFar + forwardedNow
											   completion:completion];
							}];
}

- (void)reportForwardProblems:(NSArray *)problemTargets requestedPerTarget:(NSUInteger)requestedPerTarget {
	if (!problemTargets.count)
		return;

	if (problemTargets.count == 1) {
		NSDictionary *info = problemTargets.firstObject;
		int64_t chatId = [info[@"chatId"] longLongValue];
		NSUInteger forwarded = [info[@"forwarded"] unsignedIntegerValue];
		NSString *name = [TGChatService cachedTitleForChatId:chatId];
		if (!forwarded) {
			NSString *message = name.length
				? TGStr_Toast_CouldNotForwardToChatFormat(name)
				: TGStr_Toast_CouldNotForwardMessages();
			[self showAlertTitle:@"" message:message];
			return;
		}
		NSString *message = name.length
			? TGStr_Toast_SomeMessagesForwardedToChatFormat((unsigned long)forwarded, (unsigned long)requestedPerTarget, name)
			: TGStr_Toast_SomeMessagesNotForwarded();
		[TGSnackbar showInView:self.view text:message seconds:2 onCommit:nil];
		return;
	}

	NSMutableArray *failedNames = [NSMutableArray array];
	BOOL anyPartial = NO;
	BOOL anyUnnamed = NO;
	NSUInteger totalForwarded = 0;
	for (NSDictionary *info in problemTargets) {
		NSUInteger forwarded = [info[@"forwarded"] unsignedIntegerValue];
		totalForwarded += forwarded;
		if (forwarded > 0)
			anyPartial = YES;
		NSString *name = [TGChatService cachedTitleForChatId:[info[@"chatId"] longLongValue]];
		if (name.length)
			[failedNames addObject:name];
		else
			anyUnnamed = YES;
	}

	if (!anyPartial && !anyUnnamed) {
		NSString *message = TGStr_Toast_CouldNotForwardToChatFormat([failedNames componentsJoinedByString:@", "]);
		[self showAlertTitle:@"" message:message];
		return;
	}

	if (!totalForwarded) {
		[self showAlertTitle:@"" message:TGStr_Toast_CouldNotForwardMessages()];
		return;
	}

	[TGSnackbar showInView:self.view
						text:TGStr_Toast_SomeMessagesNotForwarded()
					 seconds:2
					onCommit:nil];
}
@end

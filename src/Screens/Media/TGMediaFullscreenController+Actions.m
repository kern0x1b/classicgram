#import "TDError.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGMediaFullscreenControllerInternal.h"
#import "TGMediaPageView.h"
#import "TGClient+Messages.h"
#import "TGContactsService.h"
#import "TGFileDownloadService.h"
#import "TGMessageService.h"
#import "TGStickerCatalogService.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "UIImage+WebP.h"
#import "TGAlertView.h"
#import "UIViewController+TGListPopover.h"
#import "TGSnackbar.h"

typedef NS_ENUM(NSInteger, TGMediaFullscreenAction) {
	TGMediaFullscreenActionForward,
	TGMediaFullscreenActionSave,
	TGMediaFullscreenActionShowInChat,
	TGMediaFullscreenActionWhichSticker,
	TGMediaFullscreenActionDelete,
	TGMediaFullscreenActionDeleteForEveryone,
	TGMediaFullscreenActionDeleteForMe,
};

@implementation TGMediaFullscreenController (Actions)

#pragma mark - actions

- (void)closeTapped {
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:title message:message cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
}

- (void)actionsTapped {
	NSDictionary *item = [self currentItem];
	if (!item)
		return;

	BOOL burns = [item[@"burns"] boolValue];
	BOOL hasMessage = self.chatId != 0 && ((TDMessage *)item[@"message"]).identifier != 0;
	NSNumber *fileId = item[@"fullId"];
	BOOL hasFile = [fileId isKindOfClass:[NSNumber class]] && [fileId longLongValue] > 0;

	if (!hasMessage || burns) {
		[self presentActionsSheetWithItem:item canForward:NO canSave:YES hasFile:hasFile];
		return;
	}

	int64_t chatId = self.chatId;
	int64_t messageId = ((TDMessage *)item[@"message"]).identifier;
	__weak typeof(self) weakSelf = self;
	[TGMessageService messagePropertiesWithChatId:chatId
									 messageId:messageId
								 completion:^(TDMessageProperties *properties, TDError *error) {
									 dispatch_async(dispatch_get_main_queue(), ^{
										 typeof(self) strongSelf = weakSelf;
										 if (!strongSelf || strongSelf.chatId != chatId)
											 return;
										 NSDictionary *stillItem = [strongSelf currentItem];
										 if (
											 ((TDMessage *)stillItem[@"message"]).identifier != messageId)
											 return;
										 BOOL canForward = !error &&
											 properties.canBeForwarded;
										 BOOL canSave = !error &&
											 properties.canBeSaved;
										 [strongSelf presentActionsSheetWithItem:stillItem canForward:canForward canSave:canSave hasFile:hasFile];
									 });
								 }];
}

- (void)presentActionsSheetWithItem:(NSDictionary *)item canForward:(BOOL)canForward canSave:(BOOL)canSave hasFile:(BOOL)hasFile {
	BOOL burns = [item[@"burns"] boolValue];
	BOOL hasMessage = self.chatId != 0 && ((TDMessage *)item[@"message"]).identifier != 0;

	NSMutableArray *actions = [NSMutableArray array];
	if (hasMessage && !burns && canForward)
		[actions addObject:@(TGMediaFullscreenActionForward)];
	if (!burns && canSave)
		[actions addObject:@(TGMediaFullscreenActionSave)];
	if (hasMessage && self.onShowInChat)
		[actions addObject:@(TGMediaFullscreenActionShowInChat)];
	if (hasFile && self.onOpenStickerSet)
		[actions addObject:@(TGMediaFullscreenActionWhichSticker)];
	if (actions.count == 0)
		return;
	self.sheetActions = actions;

	NSMutableArray *otherTitles = [NSMutableArray array];
	for (NSNumber *value in actions) {
		switch ((TGMediaFullscreenAction)value.integerValue) {
		case TGMediaFullscreenActionSave:
			[otherTitles addObject:TGStr_Preview_SaveToCameraRoll()];
			break;
		case TGMediaFullscreenActionShowInChat:
			[otherTitles addObject:TGStr_MediaPlayer_ContextMenu_ShowInChat()];
			break;
		case TGMediaFullscreenActionForward:
			[otherTitles addObject:TGStr_Conversation_ContextMenuForward()];
			break;
		case TGMediaFullscreenActionWhichSticker:
			[otherTitles addObject:TGStr_StickerPack_ViewPack()];
			break;
		case TGMediaFullscreenActionDelete:
		case TGMediaFullscreenActionDeleteForEveryone:
		case TGMediaFullscreenActionDeleteForMe:
			break;
		}
	}
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.actionSheetStyle = UIActionSheetStyleBlackTranslucent;
	[sheet tg_showFromRect:_actionButton.bounds inView:_actionButton];
}

- (void)deleteTapped {
	NSDictionary *item = [self currentItem];
	if (!item)
		return;
	int64_t chatId = self.chatId;
	int64_t messageId = ((TDMessage *)item[@"message"]).identifier;
	if (chatId == 0 || messageId == 0)
		return;

	__weak typeof(self) weakSelf = self;
	[TGMessageService messagePropertiesWithChatId:chatId
									 messageId:messageId
								 completion:^(TDMessageProperties *properties, TDError *error) {
									 dispatch_async(dispatch_get_main_queue(), ^{
										 typeof(self) strongSelf = weakSelf;
										 if (!strongSelf || strongSelf.chatId != chatId)
											 return;
										 NSDictionary *stillItem = [strongSelf currentItem];
										 if (
											 ((TDMessage *)stillItem[@"message"]).identifier != messageId)
											 return;
										 BOOL canDeleteForEveryone = !error &&
											 properties.canBeDeletedForAllUsers;
										 [strongSelf presentDeleteSheetForItem:stillItem canDeleteForEveryone:canDeleteForEveryone];
									 });
								 }];
}

- (void)presentDeleteSheetForItem:(NSDictionary *)item canDeleteForEveryone:(BOOL)canDeleteForEveryone {
	BOOL secret = [TGContactsService isSecretChat:self.chatId];
	BOOL offerForEveryone = !secret && canDeleteForEveryone;

	NSString *singleTitle = [item[@"isVideo"] boolValue]
		? TGStr_Preview_DeleteVideo()
		: TGStr_Preview_DeletePhoto();

	NSMutableArray *otherTitles = [NSMutableArray array];
	if (offerForEveryone) {
		self.sheetActions = @[ @(TGMediaFullscreenActionDeleteForEveryone), @(TGMediaFullscreenActionDeleteForMe) ];
		[otherTitles addObject:TGStr_Stickers_Delete_ForEveryone()];
		[otherTitles addObject:TGStr_ChatList_DeleteForMe()];
	} else {
		self.sheetActions = @[ @(TGMediaFullscreenActionDelete) ];
		[otherTitles addObject:singleTitle];
	}

	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:0
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.actionSheetStyle = UIActionSheetStyleBlackTranslucent;
	[sheet tg_showFromRect:_deleteButton.bounds inView:_deleteButton];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (self.stickerSetChoices.count) {
		NSArray *choices = self.stickerSetChoices;
		self.stickerSetChoices = nil;
		if (index >= 0 && index < (NSInteger)choices.count)
			[self openStickerSet:choices[index]];
		return;
	}

	if (self.pendingForwardMessageId) {
		NSNumber *messageId = self.pendingForwardMessageId;
		self.pendingForwardMessageId = nil;
		if (index >= 0 && index <= 2)
			[self pushForwardPickerForMessageId:[messageId longLongValue] asCopy:(index >= 1) removeCaptions:(index == 2)];
		return;
	}

	if (index < 0 || index >= (NSInteger)self.sheetActions.count)
		return;

	switch ((TGMediaFullscreenAction)[self.sheetActions[index] integerValue]) {
	case TGMediaFullscreenActionSave:
		[self saveCurrentItem];
		break;
	case TGMediaFullscreenActionForward:
		[self forwardCurrentItem];
		break;
	case TGMediaFullscreenActionDelete:
		[self deleteCurrentItemForEveryone:[TGContactsService isSecretChat:self.chatId]];
		break;
	case TGMediaFullscreenActionDeleteForEveryone:
		[self deleteCurrentItemForEveryone:YES];
		break;
	case TGMediaFullscreenActionDeleteForMe:
		[self deleteCurrentItemForEveryone:NO];
		break;
	case TGMediaFullscreenActionShowInChat:
		[self showCurrentItemInChat];
		break;
	case TGMediaFullscreenActionWhichSticker:
		[self lookupStickerForCurrentItem];
		break;
	}
}

- (void)lookupStickerForCurrentItem {
	NSDictionary *item = [self currentItem];
	NSNumber *fileId = item[@"fullId"];
	if (![fileId isKindOfClass:[NSNumber class]] || [fileId longLongValue] <= 0)
		return;

	[_spinner startAnimating];
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService attachedStickerSetsForFileId:[fileId longLongValue] completion:^(TDStickerSets *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.spinner stopAnimating];
		NSArray *sets = error ? nil : result.sets;
		if (![sets isKindOfClass:[NSArray class]] || sets.count == 0)
			return;
		if (sets.count == 1) {
			[strongSelf openStickerSet:sets.firstObject];
			return;
		}

		strongSelf.stickerSetChoices = sets;
		NSMutableArray *otherTitles = [NSMutableArray array];
		for (TDStickerSetInfo *set in sets)
			[otherTitles addObject:set.title.length ? set.title : TGStr_Stickers_UntitledSet()];
		NSInteger destructiveButtonIndex, cancelButtonIndex;
		UIActionSheet *sheet = [TGActionSheetIndexBuilder
					sheetWithTitle:TGStr_Preview_SelectStickerSet()
						  delegate:strongSelf
					   otherTitles:otherTitles
				  destructiveIndex:-1
					   cancelTitle:TGStr_Common_Cancel()
			destructiveButtonIndex:&destructiveButtonIndex
				 cancelButtonIndex:&cancelButtonIndex];
		sheet.actionSheetStyle = UIActionSheetStyleBlackTranslucent;
		[sheet tg_showFromRect:strongSelf->_actionButton.bounds inView:strongSelf->_actionButton];
	}];
}

- (void)openStickerSet:(TDStickerSetInfo *)set {
	int64_t setId = set.identifier;
	if (setId == 0 || !self.onOpenStickerSet)
		return;

	void (^callback)(int64_t) = [self.onOpenStickerSet copy];
	[self dismissViewControllerAnimated:YES completion:^{
		callback(setId);
	}];
}

- (void)showCurrentItemInChat {
	NSDictionary *item = [self currentItem];
	int64_t messageId = ((TDMessage *)item[@"message"]).identifier;
	if (messageId == 0 || !self.onShowInChat)
		return;

	void (^callback)(int64_t) = [self.onShowInChat copy];
	[self dismissViewControllerAnimated:YES completion:^{
		callback(messageId);
	}];
}

- (void)saveCurrentItem {
	NSDictionary *item = [self currentItem];
	NSNumber *fileId = item[@"fullId"];
	if (![fileId isKindOfClass:NSNumber.class] || [fileId longLongValue] <= 0)
		return;

	BOOL isVideo = [item[@"isVideo"] boolValue];
	[_spinner startAnimating];
	_playButton.enabled = NO;
	_busyPageIndex = _currentIndex;

	NSInteger requestedIndex = _currentIndex;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[fileId longLongValue] completion:^(NSString *path) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.spinner stopAnimating];
		strongSelf.playButton.enabled = YES;
		if (strongSelf.busyPageIndex == requestedIndex)
			strongSelf.busyPageIndex = NSNotFound;
		[strongSelf updateLoadingChrome];
		if (path.length == 0) {
			[strongSelf showAlertWithTitle:TGStr_Alert_Title_CouldNotSaveMedia() message:nil];
			return;
		}
		if (isVideo) {
			if (!UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(path)) {
				[strongSelf showAlertWithTitle:TGStr_Alert_Title_CouldNotSaveVideo() message:TGStr_Chat_ThisVideoCannotBeSaved()];
				return;
			}
			UISaveVideoAtPathToSavedPhotosAlbum(path, strongSelf,
				@selector(media:didFinishSavingWithError:contextInfo:), NULL);
			return;
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			UIImage *decoded = [UIImage imageWithContentsOfFile:path];
			if (!decoded && [path.pathExtension.lowercaseString isEqualToString:@"webp"])
				decoded = [UIImage convertFromWebP:path compressedData:nil error:nil];
			dispatch_async(dispatch_get_main_queue(), ^{
				typeof(self) innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if (!decoded) {
					[innerSelf showAlertWithTitle:TGStr_Alert_Title_CouldNotSaveMedia() message:nil];
					return;
				}
				UIImageWriteToSavedPhotosAlbum(decoded, innerSelf,
					@selector(media:didFinishSavingWithError:contextInfo:), NULL);
			});
		});
	}];
}

- (void)media:(id)item didFinishSavingWithError:(NSError *)error contextInfo:(void *)contextInfo {
	if (error)
		[self showAlertWithTitle:TGStr_Alert_Title_CouldNotSaveMedia() message:nil];
	else
		[TGSnackbar showInView:self.view text:TGStr_WebApp_Download_SavedToPhotos() seconds:2 onCommit:nil];
}

- (void)forwardCurrentItem {
	NSDictionary *item = [self currentItem];
	NSNumber *messageId = @(((TDMessage *)item[@"message"]).identifier);
	if ([messageId longLongValue] == 0)
		return;

	self.pendingForwardMessageId = messageId;

	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Conversation_ForwardOptions_ForwardTitleSingle()
					  delegate:self
				   otherTitles:@[
					   TGStr_Conversation_ForwardTitle(),
					   TGStr_Conversation_ForwardOptions_HideSendersName(),
					   TGStr_Conversation_ForwardOptions_HideCaption(),
				   ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.actionSheetStyle = UIActionSheetStyleBlackTranslucent;
	[sheet tg_showFromRect:_actionButton.bounds inView:_actionButton];
}

- (void)pushForwardPickerForMessageId:(int64_t)messageId asCopy:(BOOL)asCopy removeCaptions:(BOOL)removeCaptions {
	int64_t fromChat = self.chatId;
	TGForwardPicker *picker = [[TGForwardPicker alloc] init];
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(NSArray *chatIds) {
		for (NSNumber *targetChatId in chatIds)
			[TGMessageService forwardMessages:@[ @(messageId) ]
									  fromChat:fromChat
										toChat:[targetChatId longLongValue]
										thread:0
										asCopy:asCopy
								removeCaptions:removeCaptions
										silent:NO
									completion:^(TDMessages *forwarded, TDError *error) {
										TGMediaFullscreenController *strongSelf = weakSelf;
										if (!strongSelf || (!error && forwarded.messages.count))
											return;
										[strongSelf showAlertWithTitle:TGStr_Alert_Title_CouldNotForwardMessages() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotForwardMessages())];
									}];
	};

	UINavigationController *wrapper = [[UINavigationController alloc]
		initWithRootViewController:picker];
	[self tg_presentListController:wrapper fromRect:_actionButton.bounds inView:_actionButton];
}

- (void)deleteCurrentItemForEveryone:(BOOL)forEveryone {
	NSDictionary *item = [self currentItem];
	NSNumber *messageId = @(((TDMessage *)item[@"message"]).identifier);
	if ([messageId longLongValue] == 0)
		return;

	int64_t identifier = [messageId longLongValue];
	NSInteger index = _currentIndex;

	__weak typeof(self) weakSelf = self;
	[TGMessageService deleteMessagesWithChatId:self.chatId
							   messageIds:@[ messageId ]
						  revoke:forEveryone
						   completion:^(TDOk *result, TDError *error) {
							   typeof(self) strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   if (error) {
								   [strongSelf showAlertWithTitle:TGStr_Alert_Title_CouldNotDeleteMessages() message:nil];
								   return;
							   }
							   if (strongSelf.onMessageDeleted)
								   strongSelf.onMessageDeleted(identifier);
							   [strongSelf removeItemAtIndex:index];
						   }];
}

- (void)removeItemAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)_items.count)
		return;

	[_items removeObjectAtIndex:index];
	if (_items.count == 0) {
		[self closeTapped];
		return;
	}

	for (NSNumber *key in _visiblePages.allKeys)
		[self recyclePage:_visiblePages[key] forKey:key];
	[_imageCache removeAllObjects];
	[_failedPages removeAllObjects];

	if (_currentIndex > (NSInteger)_items.count - 1)
		_currentIndex = (NSInteger)_items.count - 1;

	_validSize = CGSizeZero;
	[self layoutPagesPreservingIndex:_currentIndex];
	[self updateChromeForCurrentItem];
}

- (void)installBackgroundObserver {
	if (_backgroundObserverToken)
		return;

	__weak typeof(self) weakSelf = self;
	_backgroundObserverToken = [TGApplicationDidEnterBackground observe:^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf stopInlinePlayer];
	}];
}

- (void)removeBackgroundObserver {
	if (!_backgroundObserverToken)
		return;
	[[NSNotificationCenter defaultCenter] removeObserver:_backgroundObserverToken];
	_backgroundObserverToken = nil;
}

@end

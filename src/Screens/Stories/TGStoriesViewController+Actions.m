#import "TGStoriesViewController.h"
#import "TGStoryMenuViewController.h"
#import "TGFriendlyError.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLazyFramework.h"

#import <AVFoundation/AVFoundation.h>
#import <MobileCoreServices/MobileCoreServices.h>

#import "TGClient+Stories.h"
#import "TDLib.h"
#import "TGStoryDerivation.h"
#import "TGClient+TDSenders.h"
#import "TGStoryService.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import "TGDateUtils.h"
#import "TGImageDecode.h"
#import "TGReactionPickerView.h"
#import "RootViewController.h"
#import "TGStoryAreaEditorViewController.h"
#import "TGStoryHelpers.h"
#import "TGStoryTextViewController.h"

#import "TGStoryContactPicker.h"
#import "TGStoryViewersViewController.h"
#import "TGStoryListViewController.h"

#import "TGStoryPage.h"
#import "TGStoryPostOptions.h"
#import "TGStoryComposer.h"
#import "TGStoryStatisticsViewController.h"
#import "TGStoriesViewControllerInternal.h"
#import "TGImageRender.h"
#import "TGSettingsService.h"

@implementation TGStoriesViewController (Actions)

#pragma mark - actions

- (void)sendReaction:(NSString *)emoji {
	NSInteger storyId = [self currentStoryId];
	if (storyId == 0)
		return;

	NSString *value = emoji;
	TDReactionType *reaction = nil;
	if (value.length)
		reaction = [[TDReactionTypeEmoji alloc] initWithEmoji:value];
	NSNumber *key = [self currentStoryKey];
	__weak TGStoriesViewController *weakSelf = self;
	[TGStoryService reactToStoryWithStoryPosterChatId:_chatId storyId:storyId reactionType:reaction updateRecentReactions:YES completion:^(TDStory *story, TDError *error) {
		TGStoriesViewController *strongSelf = weakSelf;
		if (error != nil) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Reaction_Update()
				message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotUpdateReaction())
				cancelButtonTitle:TGStr_Common_OK()
				okButtonTitle:nil
				completionBlock:nil] show];
			return;
		}
		if (strongSelf == nil || key == nil)
			return;
		[strongSelf->_stories setObject:story forKey:key];
		[strongSelf updateChrome];
	}];
}

- (void)replyPressed {
	NSInteger storyId = [self currentStoryId];
	if (storyId == 0)
		return;

	int64_t chatId = _chatId;
	[self setModalPaused:YES];
	__weak TGStoriesViewController *weakSelf = self;
	TGAlertView *alert = nil;
	__block __weak TGAlertView *weakAlert = nil;
	alert = [[TGAlertView alloc] initWithTitle:nil
									   message:TGStr_Notification_Reply()
							 cancelButtonTitle:TGStr_Common_Cancel()
								 okButtonTitle:TGStr_MediaPicker_Send()
							   completionBlock:^(bool okButtonPressed) {
								   [weakSelf setModalPaused:NO];
								   if (!okButtonPressed)
									   return;
								   NSString *text = nil;
								   if ([weakAlert respondsToSelector:@selector(textFieldAtIndex:)])
									   text = [weakAlert textFieldAtIndex:0].text;
								   if (text.length == 0)
									   return;
								   [TGStoryService replyToStory:storyId
															 inChat:chatId
															   text:text
														 completion:^(TDError *error) {
									   TGStoriesViewController *innerSelf = weakSelf;
									   if (!innerSelf)
										   return;
									   if (error != nil) {
										   [[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Send()
																	   message:TGStr_Toast_CouldNotSendMessage()
															 cancelButtonTitle:TGStr_Common_OK()
																 okButtonTitle:nil
															   completionBlock:nil] show];
										   return;
									   }
									   [TGSnackbar showInView:innerSelf.view
														  text:TGStr_Story_ReplySent()
													   seconds:2
													  onCommit:nil];
								   }];
							   }];
	weakAlert = alert;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert show];
}

- (void)middlePressed {
	NSInteger storyId = [self currentStoryId];
	if (storyId == 0)
		return;

	TDStory *story = [self currentStory];
	if (story == nil)
		return;
	if ([self isOwnStory] && story.canGetInteractions) {
		TGStoryViewersViewController *viewers = [[TGStoryViewersViewController alloc] init];
		viewers.storyId = storyId;
		viewers.chatId = _chatId;
		[self.navigationController pushViewController:viewers animated:YES];
		return;
	}

	NSString *mine = TGStoryReactionEmojiOf(story.chosenReactionType);
	[self sendReaction:(mine.length > 0) ? @"" : @"❤"];
}

- (void)middleHeld:(UILongPressGestureRecognizer *)recognizer {
	if (recognizer.state != UIGestureRecognizerStateBegan)
		return;
	if ([self currentStoryId] == 0)
		return;

	TDStory *story = [self currentStory];
	if (story == nil)
		return;
	if ([self isOwnStory] && story.canGetInteractions)
		return;
	UIView *host = self.view;
	CGRect anchor = [host convertRect:_middleButton.bounds fromView:_middleButton];
	__weak TGStoriesViewController *weakSelf = self;

	[self setModalPaused:YES];
	[TGStoryService storyReactionsWithLimit:12 completion:^(NSArray *emoji, TDError *error) {
		TGStoriesViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error != nil) {
			[strongSelf setModalPaused:NO];
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Reactions() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		if (emoji.count == 0) {
			[strongSelf setModalPaused:NO];
			return;
		}

		TGReactionPickerView *picker =
			[TGReactionPickerView showForMessage:0
										  inChat:0
										fromRect:anchor
										  inView:host
										  picked:^(NSString *chosen, BOOL nowChosen) {
											  (void)nowChosen;
											  TGStoriesViewController *innerSelf = weakSelf;
											  if (innerSelf == nil)
												  return;
											  [innerSelf setModalPaused:NO];
											  if (chosen.length > 0)
												  [innerSelf sendReaction:chosen];
										  }];
		if (picker == nil) {
			[strongSelf setModalPaused:NO];
			return;
		}
		strongSelf->_reactionPicker = picker;
		[picker setEmoji:emoji reason:nil];
	}];
}

- (void)sharePressed {
	if (_repostingStory)
		return;

	NSInteger storyId = [self currentStoryId];
	if (storyId == 0)
		return;

	NSDictionary *me = [TGSettingsService me];
	if (me == nil)
		return;
	int64_t myId = TGStoryChatId(me, @"id");
	int64_t chatId = _chatId;

	_repostingStory = YES;
	__weak TGStoriesViewController *weakSelf = self;
	[TGStoryService repostStory:storyId
			   fromChat:chatId
				 asChat:myId
				caption:@""
				privacy:@"everyone"
			 completion:^(TDStory *repostedStory, TDError *error) {
				 TGStoriesViewController *strongSelf = weakSelf;
				 if (!strongSelf)
					 return;
				 strongSelf->_repostingStory = NO;
				 if (error != nil) {
					 [[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Repost()
												 message:TGFriendlyErrorText(error.message,
														 TGStr_Stories_CouldNotRepostThisStory())
										   cancelButtonTitle:TGStr_Common_OK()
											   okButtonTitle:nil
											 completionBlock:nil] show];
					 return;
				 }
				 [TGSnackbar showInView:strongSelf.view
									text:TGStr_Story_MessageReposted_Personal()
								 seconds:3
								onCommit:nil];
			 }];
}

- (NSMutableArray *)moreActions {
	TDStory *story = [self currentStory];
	NSMutableArray *actions = [[NSMutableArray alloc] init];

	if ([self currentImage] != nil) {
		TGActionSheetAction *saveAction = [TGActionSheetAction alloc];
		[actions addObject:[saveAction initWithTitle:TGStr_Story_Context_SaveToGallery()
											  action:@"save"]];
	}

	if (![self isOwnStory])
		[self appendOtherPosterActionsTo:actions];

	NSString *hashtag = [self hashtagInCaption];
	if (hashtag.length > 0) {
		[actions addObject:[[TGActionSheetAction alloc]
							   initWithTitle:TGStr_HashtagSearch_StoriesFoundInfo(hashtag)
									  action:@"hashtag"]];
	}

	[self appendStoryStateActionsTo:actions story:story];

	return actions;
}

- (void)appendOtherPosterActionsTo:(NSMutableArray *)actions {
	if ([self unreadStoryIds].count > 0) {
		TGActionSheetAction *readAction = [TGActionSheetAction alloc];
		[actions addObject:[readAction initWithTitle:TGStr_ChatList_Context_MarkAllAsRead()
											  action:@"markread"]];
	}
	TGActionSheetAction *stealthAction = [TGActionSheetAction alloc];
	[actions addObject:[stealthAction initWithTitle:TGStr_Premium_Stories_Stealth_Title()
											 action:@"stealth"]];
	[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_StoryFeed_ContextArchive() action:@"hide"]];
	[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_ReportPeer_Report() action:@"report"]];
}

- (void)appendStoryStateActionsTo:(NSMutableArray *)actions story:(TDStory *)story {
	if (story != nil && story.canBeEdited) {
		TGActionSheetAction *replaceAction = [TGActionSheetAction alloc];
		[actions addObject:[replaceAction initWithTitle:TGStr_Story_Context_Edit()
												 action:@"replace"]];
	}

	if (story != nil && story.canBeEdited && TGStoryIsVideo(story)) {
		TGActionSheetAction *coverAction = [TGActionSheetAction alloc];
		[actions addObject:[coverAction initWithTitle:TGStr_Story_SaveCover()
											   action:@"cover"]];
	}

	if (story != nil && story.canGetStatistics) {
		TGActionSheetAction *statsAction = [TGActionSheetAction alloc];
		[actions addObject:[statsAction initWithTitle:TGStr_Stats_Statistics()
											   action:@"statistics"]];
	}

	if ([TGSettingsService me] != nil) {
		TGActionSheetAction *myStoryAction = [TGActionSheetAction alloc];
		[actions addObject:[myStoryAction initWithTitle:TGStr_Settings_MyStories()
												 action:@"mystories"]];
	}

	if (story != nil && story.canToggleIsPostedToChatPage) {
		NSString *title = story.isPostedToChatPage
			? TGStr_Story_Context_RemoveFromProfile()
			: TGStr_Story_Context_SaveToProfile();
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:title action:@"profile"]];
	}

	if (story != nil && story.canSetPrivacySettings) {
		TGActionSheetAction *privacyAction = [TGActionSheetAction alloc];
		[actions addObject:[privacyAction initWithTitle:TGStr_Story_Context_Privacy()
												 action:@"privacy"]];
	}

	if (story != nil && story.canBeDeleted) {
		TGActionSheetAction *delAction = [TGActionSheetAction alloc];
		[actions addObject:[delAction initWithTitle:TGStr_Common_Delete()
											 action:@"delete"
											   type:TGActionSheetActionTypeDestructive]];
	}
}

- (void)morePressed {
	NSArray *actions = [self moreActions];

	if (actions.count == 0)
		return;

	[self setModalPaused:YES];
	__weak TGStoriesViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:nil
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 [weakSelf performMoreAction:action];
					 }
						  target:self];
	[sheet tg_showFromRect:_actionButton.bounds inView:_actionButton];
}

- (void)askStoryPrivacy {
	NSInteger storyId = [self currentStoryId];
	if (storyId == 0)
		return;

	int64_t chatId = _chatId;
	[self setModalPaused:YES];
	__weak TGStoriesViewController *weakSelf = self;
	[TGStoryService storyWithPosterChatId:chatId
								  storyId:(int32_t)storyId
							   completion:^(TDStory *story, TDError *error) {
							 TGStoriesViewController *strongSelf = weakSelf;
							 if (strongSelf == nil)
								 return;
							 if (error != nil) {
							 [strongSelf setModalPaused:NO];
							 [[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Open()
														 message:TGStr_Stories_ListLoadFailed()
											   cancelButtonTitle:TGStr_Common_OK()
												   okButtonTitle:nil
												 completionBlock:nil] show];
							 return;
						 }
						 [strongSelf presentStoryPrivacySheetForStoryId:storyId
																  exceptUserIds:TGStoryPrivacyExceptUserIdsOf(story)
																selectedUserIds:TGStoryPrivacySelectedUserIdsOf(story)];
						 }];
}

- (void)presentStoryPrivacySheetForStoryId:(NSInteger)storyId
							  exceptUserIds:(NSArray *)exceptUserIds
							selectedUserIds:(NSArray *)selectedUserIds {
	NSArray *titles = [NSArray arrayWithObjects:
			TGStr_Story_Privacy_CategoryEveryone(),
			TGStr_Story_Privacy_CategoryContacts(),
			TGStr_Story_Privacy_CategoryCloseFriends(),
			TGStr_Story_Privacy_CategorySelectedContacts(), nil];
	NSArray *values = [NSArray arrayWithObjects:
			@"everyone", @"contacts", @"closeFriends", @"selected", nil];

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	for (NSString *title in titles)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:title action:title]];

	[self setModalPaused:YES];
	__weak TGStoriesViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_Story_Context_Privacy()
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoriesViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;
						 NSInteger index = [titles indexOfObject:action];
						 if (index == NSNotFound) {
							 [strongSelf setModalPaused:NO];
							 return;
						 }
						 NSString *privacy = [values objectAtIndex:index];
						 if (![privacy isEqualToString:@"selected"]) {
							 [strongSelf setModalPaused:NO];
							 [TGStoryService setStory:storyId
												  privacy:privacy
												  userIds:exceptUserIds
											   completion:^(TDError *error) {
												   if (error == nil)
													   return;
												   [[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Privacy()
															   message:TGStr_Privacy_TheSettingCouldNotBeChanged()
													 cancelButtonTitle:TGStr_Common_OK()
														 okButtonTitle:nil
													   completionBlock:nil] show];
											   }];
							 return;
						 }

						 [TGStoryContactPicker presentFrom:strongSelf
													 title:TGStr_Story_Privacy_CategorySelectedContacts()
											   preselected:selectedUserIds
													picked:^(NSArray *userIds) {
														TGStoriesViewController *innerSelf = weakSelf;
														if (innerSelf == nil)
															return;
														[innerSelf setModalPaused:NO];
														if (userIds.count == 0)
															return;
														[TGStoryService setStory:storyId
																			 privacy:@"selected"
																			 userIds:userIds
																		  completion:^(TDError *error) {
																			  if (error == nil)
																				  return;
																			  [[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Privacy()
																						  message:TGStr_Privacy_TheSettingCouldNotBeChanged()
																			cancelButtonTitle:TGStr_Common_OK()
																					okButtonTitle:nil
																			  completionBlock:nil] show];
																		  }];
													}];
					 }
						  target:self];
	[sheet tg_showFromRect:_actionButton.bounds inView:_actionButton];
}

- (void)performMoreAction:(NSString *)action {
	[self setModalPaused:NO];

	NSInteger storyId = [self currentStoryId];
	if (storyId == 0)
		return;

	if ([action isEqualToString:@"save"]) {
		[self saveCurrentImageToPhotos];
		return;
	}

	if ([action isEqualToString:@"profile"]) {
		[self toggleOnProfileForStoryId:storyId];
		return;
	}

	if ([action isEqualToString:@"privacy"]) {
		[self askStoryPrivacy];
		return;
	}

	if ([action isEqualToString:@"hide"]) {
		[self hideStoriesFromCurrentPoster];
		return;
	}

	if ([action isEqualToString:@"delete"]) {
		[self confirmDeleteStoryId:storyId];
		return;
	}

	if ([action isEqualToString:@"report"]) {
		_reportStoryId = storyId;
		_reportChatId = _chatId;
		[self setModalPaused:YES];
		[self reportWithOptionId:[NSData data] text:@""];
		return;
	}

	if ([action isEqualToString:@"markread"]) {
		[self markRemainingRead];
		return;
	}

	if ([action isEqualToString:@"hashtag"]) {
		[self openHashtagSearch];
		return;
	}

	if ([action isEqualToString:@"replace"]) {
		[self replacePhoto];
		return;
	}

	if ([action isEqualToString:@"mystories"]) {
		[self openMyStories];
		return;
	}

	if ([action isEqualToString:@"stealth"]) {
		[self activateStealthMode];
		return;
	}

	if ([action isEqualToString:@"cover"]) {
		[self askCoverFrameChoice];
		return;
	}

	if ([action isEqualToString:@"statistics"]) {
		[self openStoryStatistics];
		return;
	}
}

- (void)activateStealthMode {
	[self setModalPaused:YES];
	__weak TGStoriesViewController *weakSelf = self;
	[TGStoryService activateStoryStealthModeWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGStoriesViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setModalPaused:NO];
		NSString *message = error == nil
			? TGStr_Stories_StealthModeActivatedInfo()
			: TGStr_Story_StealthMode_UpgradeText();
		[[[TGAlertView alloc] initWithTitle:TGStr_Premium_Stories_Stealth_Title() message:message
						  cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil
							completionBlock:nil] show];
	}];
}

- (void)askCoverFrameChoice {
	TDStoryVideo *video = TGStoryVideoOf([self currentStory]);
	NSInteger storyId = [self currentStoryId];
	if (storyId == 0 || video == nil || video.duration <= 0.0)
		return;
	double duration = video.duration;

	NSArray *titles = [NSArray arrayWithObjects:@"Start", @"25%", @"Middle", @"75%", @"End", nil];
	NSArray *fractions = [NSArray arrayWithObjects:@0.0, @0.25, @0.5, @0.75, @0.98, nil];

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	for (NSString *title in titles)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:title action:title]];

	[self setModalPaused:YES];
	int64_t chatId = _chatId;
	__weak TGStoriesViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_Story_Privacy_ChooseCoverInfo()
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoriesViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;
						 [strongSelf setModalPaused:NO];
						 NSInteger index = [titles indexOfObject:action];
						 if (index == NSNotFound)
							 return;
						 double timestamp = duration * [[fractions objectAtIndex:index] doubleValue];
						 [TGStoryService editStoryCoverWithStoryPosterChatId:chatId storyId:(int32_t)storyId coverFrameTimestamp:timestamp completion:^(__unused TDOk *ok, TDError *error) {
							 if (error == nil)
								 return;
							 [[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Edit()
														 message:TGStr_Toast_CouldNotEditStory()
											   cancelButtonTitle:TGStr_Common_OK()
												   okButtonTitle:nil
												 completionBlock:nil] show];
						 }];
					 }
						  target:self];
	[sheet tg_showFromRect:_actionButton.bounds inView:_actionButton];
}

- (void)openStoryStatistics {
	NSInteger storyId = [self currentStoryId];
	int64_t chatId = _chatId;
	if (storyId == 0 || chatId == 0)
		return;

	TGStoryStatisticsViewController *stats = [[TGStoryStatisticsViewController alloc] init];
	stats.chatId = chatId;
	stats.storyId = storyId;
	if (self.navigationController)
		[self.navigationController pushViewController:stats animated:YES];
}

- (void)saveCurrentImageToPhotos {
	if (TGStoryIsVideo([self currentStory])) {
		NSString *path = [self pageForIndex:_index].videoPath;
		if (!path.length) {
			[self reportStorySaveFailed];
			return;
		}
		if (!UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(path)) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_SaveVideo()
										 message:TGStr_Chat_ThisVideoCannotBeSaved()
							   cancelButtonTitle:TGStr_Common_OK()
								   okButtonTitle:nil
								 completionBlock:nil] show];
			return;
		}
		UISaveVideoAtPathToSavedPhotosAlbum(path, self,
			@selector(video:didFinishSavingWithError:contextInfo:), NULL);
		return;
	}

	UIImage *image = [self currentImage];
	if (image == nil)
		return;
	UIImageWriteToSavedPhotosAlbum(image, self,
		@selector(image:didFinishSavingWithError:contextInfo:), NULL);
}

- (void)reportStorySaveFailed {
	[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_SaveMedia()
								message:TGStr_Toast_CouldNotSaveMedia()
					  cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

- (void)reportStorySaveFinishedWithError:(NSError *)error {
	if (error) {
		[self reportStorySaveFailed];
		return;
	}
	[TGSnackbar showInView:self.view
					   text:TGStr_WebApp_Download_SavedToPhotos()
					seconds:3
				   onCommit:nil];
}

- (void)image:(UIImage *)image didFinishSavingWithError:(NSError *)error contextInfo:(void *)contextInfo {
	[self reportStorySaveFinishedWithError:error];
}

- (void)video:(NSString *)path didFinishSavingWithError:(NSError *)error contextInfo:(void *)contextInfo {
	[self reportStorySaveFinishedWithError:error];
}

- (void)hideStoriesFromCurrentPoster {
	int64_t chatId = _chatId;
	BOOL isChat = chatId < 0;
	__weak TGStoriesViewController *weakSelf = self;
	[TGStoryService setStorySender:chatId
							   isChat:isChat
						storiesHidden:YES
						   completion:^(TDError *error) {
		TGStoriesViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Hide()
										message:TGStr_Toast_CouldNotHideStories()
							  cancelButtonTitle:TGStr_Common_OK()
								  okButtonTitle:nil
								completionBlock:nil] show];
			return;
		}
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

- (void)toggleOnProfileForStoryId:(NSInteger)storyId {
	TDStory *story = [self currentStory];
	if (story == nil)
		return;
	BOOL onProfile = !story.isPostedToChatPage;
	NSNumber *key = [self currentStoryKey];
	int64_t chatId = _chatId;

	__weak TGStoriesViewController *weakSelf = self;
	[TGStoryService updateStoryIsPostedToChatPageWithStoryPosterChatId:chatId storyId:storyId isPostedToChatPage:onProfile completion:^(TDStory *updated, TDError *error) {
		TGStoriesViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf->_chatId != chatId)
			return;
		if (error != nil) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Privacy()
										message:TGStr_Privacy_TheSettingCouldNotBeChanged()
							  cancelButtonTitle:TGStr_Common_OK()
								  okButtonTitle:nil
								completionBlock:nil] show];
			return;
		}
		[strongSelf->_stories setObject:updated forKey:key];
		[strongSelf updateChrome];
	}];
}

- (void)confirmDeleteStoryId:(NSInteger)storyId {
	int64_t chatId = _chatId;
	__weak TGStoriesViewController *weakSelf = self;
	[[[TGAlertView alloc] initWithTitle:nil
								message:TGStr_StoryList_DeleteConfirmation_Title(1)
					  cancelButtonTitle:TGStr_Common_Cancel()
						  okButtonTitle:TGStr_Common_Delete()
						completionBlock:^(bool okButtonPressed) {
							if (!okButtonPressed)
								return;
							[TGStoryService deleteStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId completion:^(__unused TDOk *ok, TDError *error) {
								TGStoriesViewController *strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (error != nil) {
									[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Delete()
																message:TGStr_Toast_CouldNotDeleteStory()
													  cancelButtonTitle:TGStr_Common_OK()
														  okButtonTitle:nil
														completionBlock:nil] show];
									return;
								}
								[strongSelf.navigationController popViewControllerAnimated:YES];
							}];
						}] show];
}

- (void)openHashtagSearch {
	NSString *hashtag = [self hashtagInCaption];
	if (hashtag.length == 0 || self.navigationController == nil)
		return;
	TGStoryListViewController *list = [[TGStoryListViewController alloc] init];
	list.mode = TGStoryListTag;
	list.tag = hashtag;
	list.title = [NSString stringWithFormat:@"#%@", hashtag];
	[self.navigationController pushViewController:list animated:YES];
}

- (void)openVenueSearchWithProvider:(NSString *)provider venueId:(NSString *)venueId title:(NSString *)title {
	if (provider.length == 0 || venueId.length == 0 || self.navigationController == nil)
		return;
	TGStoryListViewController *list = [[TGStoryListViewController alloc] init];
	list.mode = TGStoryListVenue;
	list.venueProvider = provider;
	list.venueId = venueId;
	list.title = title.length > 0 ? title : TGStr_StoryGridScreen_TitleLocationSearch();
	[self.navigationController pushViewController:list animated:YES];
}

- (void)openMyStories {
	NSDictionary *me = [TGSettingsService me];
	if (me == nil)
		return;
	[TGStoryMenuViewController pushMenuForChatId:TGStoryChatId(me, @"id")
										   title:TGStr_StoryList_TitleSaved()
											from:self];
}

- (NSArray *)unreadStoryIds {
	NSMutableArray *unread = [[NSMutableArray alloc] init];
	for (NSNumber *key in _storyIds) {
		if (![_seen containsObject:key])
			[unread addObject:key];
	}
	return unread;
}

- (void)markRemainingRead {
	NSArray *unread = [self unreadStoryIds];
	for (NSNumber *key in unread) {
		[TGStoryService markStoryRead:[key integerValue] inChat:_chatId];
		[_seen addObject:key];
	}
	[self updateStrip];
}

- (void)replacePhoto {
	if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary]) {
		[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_PhotoLibrary()
									message:TGStr_Toast_NoPhotoLibrary()
						  cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil
							completionBlock:nil] show];
		return;
	}

	[self setModalPaused:YES];
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
	picker.allowsEditing = YES;
	picker.delegate = self;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	(void)picker;
	[self dismissViewControllerAnimated:YES completion:nil];
	[self setModalPaused:NO];
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	(void)picker;
	[self dismissViewControllerAnimated:YES completion:nil];
	[self setModalPaused:NO];

	NSInteger storyId = [self currentStoryId];
	if (storyId == 0)
		return;

	UIImage *image = [info objectForKey:UIImagePickerControllerEditedImage];
	if (![image isKindOfClass:[UIImage class]])
		image = [info objectForKey:UIImagePickerControllerOriginalImage];
	if (![image isKindOfClass:[UIImage class]])
		return;

	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"storyedit.jpg"];
	BOOL written = NO;

	@autoreleasepool {
		CGFloat side = MAX(image.size.width, image.size.height);
		UIImage *scaled = image;
		if (side > 720.0f) {
			CGFloat factor = 720.0f / side;
			CGSize target = CGSizeMake(floor(image.size.width * factor),
				floor(image.size.height * factor));
			scaled = TGRenderImage(target, YES, 1.0f, ^{
				[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
			});
		}
		image = nil;

		NSData *data = UIImageJPEGRepresentation(scaled, 0.87f);
		scaled = nil;
		if (data.length != 0)
			written = [data writeToFile:path atomically:YES];
	}

	if (!written) {
		[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Photo()
									message:TGStr_Toast_CouldNotPreparePhoto()
						  cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil
							completionBlock:nil] show];
		return;
	}

	[self applyReplacementPhotoAtPath:path forStoryId:storyId];
}

- (void)applyReplacementPhotoAtPath:(NSString *)path forStoryId:(NSInteger)storyId {
	TDStory *story = [self currentStory];
	if (story == nil) {
		[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Edit()
									message:TGStr_Toast_CouldNotEditStory()
						  cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil
							completionBlock:nil] show];
		return;
	}
	NSString *caption = story.caption.text;
	NSNumber *key = [self currentStoryKey];
	int64_t chatId = _chatId;
	__weak TGStoriesViewController *weakSelf = self;
	[TGStoryService replaceStoryPhotoAndReadWithStoryPosterChatId:chatId storyId:storyId photoPath:path caption:caption completion:^(TDStory *updated, TDError *error) {
		TGStoriesViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Edit()
										message:TGStr_Toast_CouldNotEditStory()
							  cancelButtonTitle:TGStr_Common_OK()
								  okButtonTitle:nil
								completionBlock:nil] show];
			return;
		}
		TGStoriesViewController *innerSelf = weakSelf;
		if (innerSelf == nil || key == nil || innerSelf->_chatId != chatId)
			return;
		[innerSelf->_stories setObject:updated forKey:key];
		TGStoryPage *page = [innerSelf pageForIndex:innerSelf->_index];
		if (page != nil && [page.itemId isEqual:key]) {
			[page setCaption:updated.caption.text];
			[page setAreas:updated.areas];
			[innerSelf loadPhotoForPage:page story:updated];
		}
		[innerSelf updateChrome];
	}];
}

- (void)reportWithOptionId:(NSData *)optionId text:(NSString *)text {
	NSInteger storyId = _reportStoryId;
	int64_t chatId = _reportChatId;
	if (storyId == 0)
		return;

	__weak TGStoriesViewController *weakSelf = self;
	[TGStoryService reportStoryWithStoryPosterChatId:chatId storyId:storyId optionId:optionId text:text completion:^(TDReportStoryResult *result, TDError *error) {
		TGStoriesViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error != nil) {
			[strongSelf setModalPaused:NO];
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Report()
										message:TGStr_Stories_CouldNotReportThisStory()
							  cancelButtonTitle:TGStr_Common_OK()
								  okButtonTitle:nil
								completionBlock:nil] show];
			return;
		}
		[strongSelf handleReportResult:result];
	}];
}

- (void)handleReportResult:(TDReportStoryResult *)result {
	if (result.kind == TDReportStoryResultKindReportStoryResultOk) {
		[self setModalPaused:NO];
		[[[TGAlertView alloc] initWithTitle:TGStr_Info_Report_Sent()
									message:TGStr_Report_Succeed()
						  cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil
							completionBlock:nil] show];
		return;
	}

	if (result.kind == TDReportStoryResultKindReportStoryResultOptionRequired) {
		[self presentReportOptions:(TDReportStoryResultOptionRequired *)result];
		return;
	}

	if (result.kind == TDReportStoryResultKindReportStoryResultTextRequired) {
		TDReportStoryResultTextRequired *textRequired = (TDReportStoryResultTextRequired *)result;
		[self askReportCommentWithOptionId:textRequired.optionId optional:textRequired.isOptional];
		return;
	}

	[self setModalPaused:NO];
	[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Report()
								message:TGStr_Stories_CouldNotReportThisStory()
					  cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

- (void)presentReportOptions:(TDReportStoryResultOptionRequired *)result {
	NSMutableArray *actions = [[NSMutableArray alloc] init];
	NSMutableArray *validOptions = [[NSMutableArray alloc] init];
	NSString *actionPrefix = @"report-option-";
	for (TDReportOption *option in result.options) {
		if (option.text.length == 0)
			continue;
		NSString *action = [actionPrefix stringByAppendingFormat:@"%lu", (unsigned long)validOptions.count];
		[validOptions addObject:option];
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:option.text action:action]];
	}
	if (actions.count == 0) {
		[self setModalPaused:NO];
		[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Report()
									message:TGStr_Stories_CouldNotReportThisStory()
						  cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil
							completionBlock:nil] show];
		return;
	}

	__weak TGStoriesViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:result.title
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoriesViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;
						 if (![action hasPrefix:actionPrefix]) {
							 [strongSelf setModalPaused:NO];
							 return;
						 }
						 NSInteger index = [[action substringFromIndex:actionPrefix.length] integerValue];
						 if (index < 0 || index >= (NSInteger)validOptions.count) {
							 [strongSelf setModalPaused:NO];
							 return;
						 }
						 TDReportOption *option = [validOptions objectAtIndex:(NSUInteger)index];
						 [strongSelf reportWithOptionId:option.identifier text:@""];
					 }
						  target:self];
	[sheet tg_showFromRect:_actionButton.bounds inView:_actionButton];
}

- (void)askReportCommentWithOptionId:(NSData *)optionId optional:(BOOL)optional {
	__weak TGStoriesViewController *weakSelf = self;
	TGAlertView *alert = nil;
	__block __weak TGAlertView *weakAlert = nil;
	NSString *cancelTitle = optional ? TGStr_PhotoEditor_Skip() : TGStr_Common_Cancel();
	alert = [[TGAlertView alloc] initWithTitle:nil
									   message:TGStr_ShareMenu_Comment()
							 cancelButtonTitle:cancelTitle
								 okButtonTitle:TGStr_MediaPicker_Send()
							   completionBlock:^(bool okButtonPressed) {
								   TGStoriesViewController *strongSelf = weakSelf;
								   if (strongSelf == nil)
									   return;
								   if (!okButtonPressed) {
									   if (optional)
										   [strongSelf reportWithOptionId:optionId text:@""];
									   else
										   [strongSelf setModalPaused:NO];
									   return;
								   }
								   NSString *text = nil;
								   if ([weakAlert respondsToSelector:@selector(textFieldAtIndex:)])
									   text = [weakAlert textFieldAtIndex:0].text;
								   [strongSelf reportWithOptionId:optionId text:(text ?: @"")];
							   }];
	weakAlert = alert;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert show];
}

@end

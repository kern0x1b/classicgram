#import "TGTopicsViewControllerInternal.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGForumTopicService.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Forums.h"

static int64_t TGTopicsIconEmojiId(TDSticker *sticker) {
	if (sticker.fullType.kind != TDStickerFullTypeKindStickerFullTypeCustomEmoji)
		return 0;
	return ((TDStickerFullTypeCustomEmoji *)sticker.fullType).customEmojiId;
}

@implementation TGTopicsViewController (CreateAndRename)

- (void)beginCreatingTopic {
	if (!self.canCreateTopics)
		return;

	NSArray *colours = [TGForumTopicService forumTopicIconColors];
	if (![colours isKindOfClass:[NSArray class]])
		colours = @[];

	TGTopicComposeController *compose = [[TGTopicComposeController alloc] init];
	compose.colours = colours;
	compose.selectedColour = colours.count ? [colours[0] integerValue] : 0;

	__weak typeof(self) weakSelf = self;
	compose.onCreate = ^(NSString *name, NSInteger colour) {
		TGTopicsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.pendingColour = colour;
		strongSelf.pendingName = name;
		[strongSelf.navigationController popToViewController:strongSelf animated:YES];
		[strongSelf performSelector:@selector(chooseIconForPendingName) withObject:nil afterDelay:0.35];
	};

	[self.navigationController pushViewController:compose animated:YES];
}

- (void)askTopicNameForEdit:(TDForumTopic *)topic {
	self.actionTopic = topic;
	UIAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_CreateTopic_EditTitle()
						 message:TGStr_CreateTopic_EnterTopicTitle()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	alert.tag = kTopicNameAlertEdit;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].text = topic.info.name;
	}
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex) {
		self.actionTopic = nil;
		return;
	}

	if (alertView.tag == kTopicDeleteAlert) {
		TDForumTopic *t = self.actionTopic;
		self.actionTopic = nil;
		[self deleteTopic:[self topicIdOf:t]];
		return;
	}

	if (![alertView respondsToSelector:@selector(textFieldAtIndex:)])
		return;

	NSString *name = [[alertView textFieldAtIndex:0].text
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (name.length == 0) {
		[self showError:TGStr_Topics_NameRequired()];
		return;
	}

	if (alertView.tag == kTopicNameAlertEdit)
		[self chooseIconForName:name editing:YES];
}

- (NSArray *)availableIconChoices {
	NSMutableArray *clean = [NSMutableArray array];
	for (TDSticker *icon in self.iconChoices) {
		if (!icon.emoji.length)
			continue;
		[clean addObject:icon];
		if (clean.count >= 8)
			break;
	}
	return clean;
}

- (void)chooseIconForPendingName {
	NSString *name = self.pendingName;
	self.pendingName = nil;
	if (name.length)
		[self chooseIconForName:name editing:NO];
}

- (void)chooseIconForName:(NSString *)name editing:(BOOL)editing {
	NSArray *icons = [self availableIconChoices];
	NSMutableArray *actions = [NSMutableArray array];

	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:(editing ? TGStr_Topics_KeepIcon() : TGStr_Topics_NoIcon())
								  action:@"none"]];

	for (NSInteger i = 0; i < icons.count; i++) {
		TDSticker *icon = icons[i];
		[actions addObject:[[TGActionSheetAction alloc]
							   initWithTitle:icon.emoji
									  action:[NSString stringWithFormat:@"icon%lu", (unsigned long)i]]];
	}

	if (editing)
		[actions addObject:[[TGActionSheetAction alloc]
							   initWithTitle:TGStr_Topics_ColourOnly()
									  action:@"clear"]];

	TGActionSheetAction *cancelAction = [TGActionSheetAction alloc];
	cancelAction = [cancelAction initWithTitle:TGStr_Common_Cancel()
										action:@"cancel"
										  type:TGActionSheetActionTypeCancel];
	[actions addObject:cancelAction];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:nil
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 TGTopicsViewController *strongSelf = weakSelf;
						 strongSelf.currentActionSheet = nil;
						 if (!strongSelf)
							 return;
						 if ([action isEqualToString:@"cancel"]) {
							 strongSelf.actionTopic = nil;
							 return;
						 }

						 int64_t emojiId = 0;
						 BOOL changeIcon = YES;
						 if ([action isEqualToString:@"none"])
							 changeIcon = !editing;
						 else if (![action isEqualToString:@"clear"]) {
							 NSInteger index = [[action substringFromIndex:4] integerValue];
							 if (index >= 0 && index < (NSInteger)icons.count)
								 emojiId = TGTopicsIconEmojiId(icons[(NSUInteger)index]);
						 }

						 if (editing)
							 [strongSelf commitEditWithName:name changeIcon:changeIcon iconEmojiId:emojiId];
						 else
							 [strongSelf commitCreateWithName:name iconEmojiId:emojiId];
					 }
						  target:self];
	self.currentActionSheet = sheet;

	if (editing)
		[self.currentActionSheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
	else
		[self.currentActionSheet tg_showFromBarButtonItem:self.navigationItem.rightBarButtonItems.firstObject inView:self.view];
}

- (NSInteger)iconColourForName:(NSString *)name {
	NSArray *colours = [TGForumTopicService forumTopicIconColors];
	if (![colours isKindOfClass:[NSArray class]] || colours.count == 0)
		return 0;
	NSInteger index = (NSUInteger)labs((long)name.hash) % colours.count;
	id colour = colours[index];
	return [colour isKindOfClass:[NSNumber class]] ? [colour integerValue] : 0;
}

- (void)commitCreateWithName:(NSString *)name iconEmojiId:(int64_t)emojiId {
	NSInteger colour = self.pendingColour > 0
		? self.pendingColour
		: [self iconColourForName:name];
	self.pendingColour = 0;

	TDForumTopicIcon *icon = [[TDForumTopicIcon alloc] initWithColor:(int32_t)colour customEmojiId:emojiId];
	__weak typeof(self) weakSelf = self;
	[TGForumTopicService createForumTopicWithChatId:self.chatId name:name icon:icon completion:^(__unused TDForumTopicInfo *info, TDError *error) {
		if (error)
			[weakSelf showError:TGStr_Topics_CouldNotCreate()];
		[weakSelf loadFirstPage];
	}];
}

- (void)commitEditWithName:(NSString *)name changeIcon:(BOOL)changeIcon iconEmojiId:(int64_t)emojiId {
	TDForumTopic *t = self.actionTopic;
	if (!t)
		return;

	int32_t topicId = [self topicIdOf:t];
	self.actionTopic = nil;

	__weak typeof(self) weakSelf = self;
	[TGForumTopicService editForumTopicWithChatId:self.chatId forumTopicId:topicId name:name editIconCustomEmoji:changeIcon iconCustomEmojiId:(changeIcon ? emojiId : 0) completion:^(__unused TDOk *ok, TDError *error) {
		if (error)
			[weakSelf showError:TGStr_Topics_CouldNotEdit()];
		[weakSelf loadFirstPage];
	}];
}

@end

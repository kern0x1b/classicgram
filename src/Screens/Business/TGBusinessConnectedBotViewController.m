#import "TGBusinessConnectedBotViewController.h"
#import "TGBusinessConnectedBotScreen.h"
#import "TGTableRow.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGUserDisplayNameStore.h"
#import "TGBusinessBotSearchViewController.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TDLib.h"

@interface TGBusinessConnectedBotViewController () <TGBusinessConnectedBotScreenSource>

@property (nonatomic, assign) int64_t botUserId;
@property (nonatomic, copy) NSString *botName;
@property (nonatomic, assign) BOOL recipientExistingChats;
@property (nonatomic, assign) BOOL recipientNewChats;
@property (nonatomic, assign) BOOL recipientContacts;
@property (nonatomic, assign) BOOL recipientNonContacts;
@property (nonatomic, copy) NSArray *recipientChatIds;
@property (nonatomic, copy) NSArray *recipientExcludedChatIds;
@property (nonatomic, assign) BOOL recipientExcludeSelected;
@property (nonatomic, strong) TDBusinessBotRights *rights;

@end

static NSDictionary *TGBusinessBotNoRightFlags(void) {
	NSMutableDictionary *flags = [NSMutableDictionary dictionary];
	for (NSString *name in [TDBusinessBotRights flagNames])
		flags[name] = @NO;
	return flags;
}

@implementation TGBusinessConnectedBotViewController

- (instancetype)init {
	self = [super init];
	if (self) {
		_rights = [TDBusinessBotRights objectWithFlags:TGBusinessBotNoRightFlags()];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (NSArray *)rightsList {
	return @[
		@[ @"can_reply", TGStr_ChatbotSetup_Rights_ReplyToMessages() ],
		@[ @"can_read_messages", TGStr_ChatbotSetup_Rights_MarkAsRead() ],
		@[ @"can_delete_sent_messages", TGStr_ChatbotSetup_Rights_DeleteSentMessages() ],
		@[ @"can_delete_all_messages", TGStr_ChatbotSetup_Rights_DeleteReceivedMessages() ],
		@[ @"can_edit_name", TGStr_ChatbotSetup_Rights_EditName() ],
		@[ @"can_edit_bio", TGStr_ChatbotSetup_Rights_EditBio() ],
		@[ @"can_edit_profile_photo", TGStr_ChatbotSetup_Rights_EditProfilePhoto() ],
		@[ @"can_edit_username", TGStr_ChatbotSetup_Rights_EditUsername() ],
		@[ @"can_view_gifts_and_stars", TGStr_ChatbotSetup_Rights_ViewGifts() ],
		@[ @"can_sell_gifts", TGStr_ChatbotSetup_Rights_SellGifts() ],
		@[ @"can_change_gift_settings", TGStr_ChatbotSetup_Rights_ChangeGiftSettings() ],
		@[ @"can_transfer_and_upgrade_gifts", TGStr_ChatbotSetup_Rights_TransferAndUpgradeGifts() ],
		@[ @"can_transfer_stars", TGStr_ChatbotSetup_Rights_TransferStars() ],
		@[ @"can_manage_stories", TGStr_ChatbotSetup_Rights_ManageStories() ],
	];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessConnectedBotWithCompletion:^(TDBusinessConnectedBot *bot, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadBusinessSettings()
						   seconds:2
						  onCommit:nil];
			return;
		}
		strongSelf.botUserId = bot.botUserId;
		strongSelf.botName = strongSelf.botUserId ? [TGUserDisplayNameStore nameForUserId:strongSelf.botUserId] : nil;
		[strongSelf applyRecipients:bot.recipients];
		strongSelf.rights = bot.rights ?: [TDBusinessBotRights objectWithFlags:TGBusinessBotNoRightFlags()];
		[strongSelf refreshScreen];
	}];
}

- (void)applyRecipients:(TDBusinessRecipients *)recipients {
	self.recipientExistingChats = recipients.selectExistingChats;
	self.recipientNewChats = recipients.selectNewChats;
	self.recipientContacts = recipients.selectContacts;
	self.recipientNonContacts = recipients.selectNonContacts;
	self.recipientChatIds = recipients.chatIds ?: @[];
	self.recipientExcludedChatIds = recipients.excludedChatIds ?: @[];
	self.recipientExcludeSelected = recipients.excludeSelected;
}

- (TDBusinessRecipients *)recipientsForSave {
	return [[TDBusinessRecipients alloc] initWithChatIds:self.recipientChatIds ?: @[]
										 excludedChatIds:self.recipientExcludedChatIds ?: @[]
									 selectExistingChats:self.recipientExistingChats
										  selectNewChats:self.recipientNewChats
										  selectContacts:self.recipientContacts
									   selectNonContacts:self.recipientNonContacts
										 excludeSelected:self.recipientExcludeSelected];
}

- (NSString *)botDetail {
	return self.botName.length ? self.botName : TGStr_GroupInfo_SharedMediaNone();
}

- (BOOL)hasBot {
	return self.botUserId != 0;
}

- (BOOL)canSave {
	return self.botUserId != 0;
}

- (NSArray *)recipientRows {
	__weak typeof(self) weakSelf = self;
	return @[
		[TGTableRow switchRowWithIdentifier:@"recipient_existing_chats"
			title:TGStr_BusinessMessageSetup_Recipients_CategoryExistingChats()
			on:self.recipientExistingChats
			changed:^(BOOL on) { weakSelf.recipientExistingChats = on; }],
		[TGTableRow switchRowWithIdentifier:@"recipient_new_chats"
			title:TGStr_BusinessMessageSetup_Recipients_CategoryNewChats()
			on:self.recipientNewChats
			changed:^(BOOL on) { weakSelf.recipientNewChats = on; }],
		[TGTableRow switchRowWithIdentifier:@"recipient_contacts"
			title:TGStr_BusinessMessageSetup_Recipients_CategoryContacts()
			on:self.recipientContacts
			changed:^(BOOL on) { weakSelf.recipientContacts = on; }],
		[TGTableRow switchRowWithIdentifier:@"recipient_non_contacts"
			title:TGStr_BusinessMessageSetup_Recipients_CategoryNonContacts()
			on:self.recipientNonContacts
			changed:^(BOOL on) { weakSelf.recipientNonContacts = on; }],
	];
}

- (NSArray *)rightRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSArray *pair in [self rightsList]) {
		NSString *key = pair[0];
		TGTableRow *row = [TGTableRow switchRowWithIdentifier:key
														title:pair[1]
														   on:[self.rights.flagDictionary[key] boolValue]
													  changed:^(BOOL on) {
															NSMutableDictionary *flags = [weakSelf.rights.flagDictionary mutableCopy];
															flags[key] = @(on);
															weakSelf.rights = [TDBusinessBotRights objectWithFlags:flags];
														}];
		[rows addObject:[row wrappingTitleToLines:0]];
	}
	return rows;
}

- (void)askForBotUsername {
	TGBusinessBotSearchViewController *search = [[TGBusinessBotSearchViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	search.onPick = ^(int64_t userId, NSString *name) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.botUserId = userId;
		strongSelf.botName = name;
		[strongSelf refreshScreen];
	};
	[self.navigationController pushViewController:search animated:YES];
}

- (void)save {
	if (!self.botUserId)
		return;
	if (!self.recipientExistingChats && !self.recipientNewChats && !self.recipientContacts && !self.recipientNonContacts) {
		[self showAlert:TGStr_BusinessMessageSetup_Recipients_NoneSelected()];
		return;
	}
	__weak typeof(self) weakSelf = self;
	void (^completion)(TDError *) = ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotSaveBotSettings()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[TGSnackbar showInView:strongSelf.navigationController.view
						  text:TGStr_PeerInfo_SavedMessagesTabTitle()
					   seconds:2
					  onCommit:nil];
		[strongSelf.navigationController popViewControllerAnimated:YES];
	};
	[TGBusinessService setBusinessConnectedBotUserId:self.botUserId
										  recipients:[self recipientsForSave]
											  rights:self.rights
										  completion:completion];
}

- (void)showAlert:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (void)confirmDisconnect {
	__weak typeof(self) weakSelf = self;
	UIAlertView *confirm = [[TGAlertView alloc]
			initWithTitle:TGStr_Business_DisconnectBot()
				  message:TGStr_Business_DisconnectBotConfirmText()
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:TGStr_Business_DisconnectBot()
		  completionBlock:^(bool okButtonPressed) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  if (!strongSelf || !okButtonPressed)
				  return;
			  [strongSelf disconnect];
		  }];
	[confirm show];
}

- (void)disconnect {
	int64_t botUserId = self.botUserId;
	if (!botUserId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBusinessService deleteBusinessConnectedBotUserId:botUserId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotDisconnectBot()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[TGSnackbar showInView:strongSelf.navigationController.view
						  text:TGStr_Business_BotDisconnected()
					   seconds:2
					  onCommit:nil];
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

@end

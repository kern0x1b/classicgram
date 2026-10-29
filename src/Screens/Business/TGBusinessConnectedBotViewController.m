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

@implementation TGBusinessConnectedBotViewController

- (instancetype)init {
	__block __weak TGBusinessConnectedBotViewController *source = nil;
	self = [super initWithBuilder:^{ return TGBusinessConnectedBotScreenBuild(source); } style:TGBusinessConnectedBotScreenStyle()];
	if (self) {
		source = self;
		_rights = [TDBusinessBotRights objectWithFlags:nil];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (NSArray *)rightsList {
	return @[
		@[ @"canReply", TGStr_ChatbotSetup_Rights_ReplyToMessages() ],
		@[ @"canReadMessages", TGStr_ChatbotSetup_Rights_MarkAsRead() ],
		@[ @"canDeleteSentMessages", TGStr_ChatbotSetup_Rights_DeleteSentMessages() ],
		@[ @"canDeleteAllMessages", TGStr_ChatbotSetup_Rights_DeleteReceivedMessages() ],
		@[ @"canEditName", TGStr_ChatbotSetup_Rights_EditName() ],
		@[ @"canEditBio", TGStr_ChatbotSetup_Rights_EditBio() ],
		@[ @"canEditProfilePhoto", TGStr_ChatbotSetup_Rights_EditProfilePhoto() ],
		@[ @"canEditUsername", TGStr_ChatbotSetup_Rights_EditUsername() ],
		@[ @"canViewGiftsAndStars", TGStr_ChatbotSetup_Rights_ViewGifts() ],
		@[ @"canSellGifts", TGStr_ChatbotSetup_Rights_SellGifts() ],
		@[ @"canChangeGiftSettings", TGStr_ChatbotSetup_Rights_ChangeGiftSettings() ],
		@[ @"canTransferAndUpgradeGifts", TGStr_ChatbotSetup_Rights_TransferAndUpgradeGifts() ],
		@[ @"canTransferStars", TGStr_ChatbotSetup_Rights_TransferStars() ],
		@[ @"canManageStories", TGStr_ChatbotSetup_Rights_ManageStories() ],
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
		strongSelf.rights = bot.rights ?: [TDBusinessBotRights objectWithFlags:nil];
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

- (TDBusinessBotRights *)rightsSetting:(NSString *)key on:(BOOL)on {
	NSMutableDictionary *flags = [(self.rights.flagDictionary ?: @{}) mutableCopy];
	flags[key] = @(on);
	return [TDBusinessBotRights objectWithFlags:flags];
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
													  changed:^(BOOL on) { weakSelf.rights = [weakSelf rightsSetting:key on:on]; }];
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

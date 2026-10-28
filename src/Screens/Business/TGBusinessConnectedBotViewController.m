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
@property (nonatomic, strong) NSMutableDictionary *rights;

@end

@implementation TGBusinessConnectedBotViewController

- (instancetype)init {
	__block __weak TGBusinessConnectedBotViewController *source = nil;
	self = [super initWithBuilder:^{ return TGBusinessConnectedBotScreenBuild(source); } style:TGBusinessConnectedBotScreenStyle()];
	if (self) {
		source = self;
		_rights = [NSMutableDictionary dictionary];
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
	[TGBusinessService businessConnectedBotWithCompletion:^(NSDictionary *bot, TDError *error) {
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
		strongSelf.botUserId = [bot[@"botUserId"] longLongValue];
		strongSelf.botName = strongSelf.botUserId ? [TGUserDisplayNameStore nameForUserId:strongSelf.botUserId] : nil;
		NSDictionary *recipients = bot[@"recipients"];
		strongSelf.recipientExistingChats = [recipients[@"existingChats"] boolValue];
		strongSelf.recipientNewChats = [recipients[@"newChats"] boolValue];
		strongSelf.recipientContacts = [recipients[@"contacts"] boolValue];
		strongSelf.recipientNonContacts = [recipients[@"nonContacts"] boolValue];
		strongSelf.recipientChatIds = [recipients[@"chatIds"] isKindOfClass:NSArray.class] ? recipients[@"chatIds"] : @[];
		strongSelf.recipientExcludedChatIds = [recipients[@"excludedChatIds"] isKindOfClass:NSArray.class] ? recipients[@"excludedChatIds"] : @[];
		strongSelf.recipientExcludeSelected = [recipients[@"excludeSelected"] boolValue];
		NSDictionary *rights = bot[@"rights"];
		strongSelf.rights = rights ? [rights mutableCopy] : [NSMutableDictionary dictionary];
		[strongSelf refreshScreen];
	}];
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
			on:[self.rights[key] boolValue]
			changed:^(BOOL on) { weakSelf.rights[key] = @(on); }];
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
	NSDictionary *recipients = @{
		@"existingChats" : @(self.recipientExistingChats),
		@"newChats" : @(self.recipientNewChats),
		@"contacts" : @(self.recipientContacts),
		@"nonContacts" : @(self.recipientNonContacts),
		@"chatIds" : self.recipientChatIds ?: @[],
		@"excludedChatIds" : self.recipientExcludedChatIds ?: @[],
		@"excludeSelected" : @(self.recipientExcludeSelected),
	};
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
										  recipients:recipients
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

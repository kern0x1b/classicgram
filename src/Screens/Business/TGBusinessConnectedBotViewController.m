#import "TGBusinessConnectedBotViewController.h"
#import "TGBusinessConnectedBotListBridge.h"
#import "TGActionSheet.h"
#import "TGBusinessBotToggleModel.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGUserDisplayNameStore.h"
#import "TGBusinessBotSearchViewController.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TDLib.h"

@interface TGBusinessConnectedBotViewController () <TGBusinessConnectedBotListHandler>

@property (nonatomic, strong) TGBusinessConnectedBotListBridge *list;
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
@property (nonatomic, copy) NSString *formErrorText;

@end

@implementation TGBusinessConnectedBotViewController

- (instancetype)init {
	TGBusinessConnectedBotListBridge *list = [[TGBusinessConnectedBotListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_rights = [[TDBusinessBotRights alloc] init];
	}
	return self;
}

- (NSArray *)recipientModels {
	return @[
		[TGBusinessBotToggleModel modelWithIdentifier:@"recipient_existing_chats"
			title:TGStr_BusinessMessageSetup_Recipients_CategoryExistingChats()],
		[TGBusinessBotToggleModel modelWithIdentifier:@"recipient_new_chats"
			title:TGStr_BusinessMessageSetup_Recipients_CategoryNewChats()],
		[TGBusinessBotToggleModel modelWithIdentifier:@"recipient_contacts"
			title:TGStr_BusinessMessageSetup_Recipients_CategoryContacts()],
		[TGBusinessBotToggleModel modelWithIdentifier:@"recipient_non_contacts"
			title:TGStr_BusinessMessageSetup_Recipients_CategoryNonContacts()],
	];
}

- (NSArray *)rightModels {
	NSMutableArray *models = [NSMutableArray array];
	for (NSArray *pair in [self rightsList])
		[models addObject:[TGBusinessBotToggleModel modelWithIdentifier:[TDBusinessBotRights nameOfFlag:(TDBusinessBotRightsFlag)[pair[0] integerValue]] title:pair[1]]];
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGBusinessConnectedBotModels *container, NSError *error))completion {
	TGBusinessConnectedBotModels *container = [[TGBusinessConnectedBotModels alloc] init];
	container.recipients = [self recipientModels];
	container.rights = [self rightModels];
	completion(container, nil);
}

- (void)refreshModels {
	self.list.recipientsModels = [self recipientModels];
	self.list.rightsModels = [self rightModels];
	[self refreshScreen];
}

- (BOOL)isSelectedRecipientsModel:(TGBusinessBotToggleModel *)model {
	NSString *key = model.identifier;
	if ([key isEqualToString:@"recipient_existing_chats"])
		return self.recipientExistingChats;
	if ([key isEqualToString:@"recipient_new_chats"])
		return self.recipientNewChats;
	if ([key isEqualToString:@"recipient_contacts"])
		return self.recipientContacts;
	if ([key isEqualToString:@"recipient_non_contacts"])
		return self.recipientNonContacts;
	return NO;
}

- (void)setRecipientsModel:(TGBusinessBotToggleModel *)model on:(BOOL)on {
	NSString *key = model.identifier;
	if ([key isEqualToString:@"recipient_existing_chats"])
		self.recipientExistingChats = on;
	else if ([key isEqualToString:@"recipient_new_chats"])
		self.recipientNewChats = on;
	else if ([key isEqualToString:@"recipient_contacts"])
		self.recipientContacts = on;
	else if ([key isEqualToString:@"recipient_non_contacts"])
		self.recipientNonContacts = on;
}

- (NSInteger)rightsFlagForModel:(TGBusinessBotToggleModel *)model {
	for (NSInteger flag = 0; flag < TDBusinessBotRightsFlagCount; flag++)
		if ([[TDBusinessBotRights nameOfFlag:(TDBusinessBotRightsFlag)flag] isEqualToString:model.identifier])
			return flag;
	return -1;
}

- (BOOL)isSelectedRightsModel:(TGBusinessBotToggleModel *)model {
	NSInteger flag = [self rightsFlagForModel:model];
	return flag >= 0 && [self.rights valueOfFlag:(TDBusinessBotRightsFlag)flag];
}

- (void)setRightsModel:(TGBusinessBotToggleModel *)model on:(BOOL)on {
	NSInteger flag = [self rightsFlagForModel:model];
	if (flag < 0)
		return;
	self.rights = [self.rights objectBySettingFlag:(TDBusinessBotRightsFlag)flag to:on];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (NSArray *)rightsList {
	return @[
		@[ @(TDBusinessBotRightsFlagCanReply), TGStr_ChatbotSetup_Rights_ReplyToMessages() ],
		@[ @(TDBusinessBotRightsFlagCanReadMessages), TGStr_ChatbotSetup_Rights_MarkAsRead() ],
		@[ @(TDBusinessBotRightsFlagCanDeleteSentMessages), TGStr_ChatbotSetup_Rights_DeleteSentMessages() ],
		@[ @(TDBusinessBotRightsFlagCanDeleteAllMessages), TGStr_ChatbotSetup_Rights_DeleteReceivedMessages() ],
		@[ @(TDBusinessBotRightsFlagCanEditName), TGStr_ChatbotSetup_Rights_EditName() ],
		@[ @(TDBusinessBotRightsFlagCanEditBio), TGStr_ChatbotSetup_Rights_EditBio() ],
		@[ @(TDBusinessBotRightsFlagCanEditProfilePhoto), TGStr_ChatbotSetup_Rights_EditProfilePhoto() ],
		@[ @(TDBusinessBotRightsFlagCanEditUsername), TGStr_ChatbotSetup_Rights_EditUsername() ],
		@[ @(TDBusinessBotRightsFlagCanViewGiftsAndStars), TGStr_ChatbotSetup_Rights_ViewGifts() ],
		@[ @(TDBusinessBotRightsFlagCanSellGifts), TGStr_ChatbotSetup_Rights_SellGifts() ],
		@[ @(TDBusinessBotRightsFlagCanChangeGiftSettings), TGStr_ChatbotSetup_Rights_ChangeGiftSettings() ],
		@[ @(TDBusinessBotRightsFlagCanTransferAndUpgradeGifts), TGStr_ChatbotSetup_Rights_TransferAndUpgradeGifts() ],
		@[ @(TDBusinessBotRightsFlagCanTransferStars), TGStr_ChatbotSetup_Rights_TransferStars() ],
		@[ @(TDBusinessBotRightsFlagCanManageStories), TGStr_ChatbotSetup_Rights_ManageStories() ],
	];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessConnectedBotWithCompletion:^(TDBusinessConnectedBot *bot, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.formErrorText = TGStr_Toast_CouldNotLoadBusinessSettings();
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.formErrorText = nil;
		strongSelf.botUserId = bot.botUserId;
		strongSelf.botName = strongSelf.botUserId ? [TGUserDisplayNameStore nameForUserId:strongSelf.botUserId] : nil;
		[strongSelf applyRecipients:bot.recipients];
		strongSelf.rights = bot.rights ?: [[TDBusinessBotRights alloc] init];
		[strongSelf refreshModels];
	}];
}

- (void)applyRecipients:(TDBusinessRecipients *)recipients {
	self.recipientExistingChats = recipients.selectExistingChats;
	self.recipientNewChats = recipients.selectNewChats;
	self.recipientContacts = recipients.selectContacts;
	self.recipientNonContacts = recipients.selectNonContacts;
	self.recipientChatIds = recipients.chatIds;
	self.recipientExcludedChatIds = recipients.excludedChatIds;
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

- (NSString *)footerText {
	return self.formErrorText ?: TGStr_ChatbotSetup_Text();
}

- (BOOL)formFailed {
	return self.formErrorText != nil;
}

- (BOOL)hasBot {
	return self.botUserId != 0;
}

- (BOOL)hasRecipients {
	return self.recipientExistingChats || self.recipientNewChats || self.recipientContacts || self.recipientNonContacts;
}

- (BOOL)recipientsInvalid {
	return ![self hasRecipients];
}

- (NSString *)recipientsFooter {
	return [self recipientsInvalid] ? TGStr_BusinessMessageSetup_Recipients_NoneSelected() : nil;
}

- (BOOL)canSave {
	return self.botUserId != 0 && [self hasRecipients];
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
		[strongSelf refreshModels];
	};
	[self.navigationController pushViewController:search animated:YES];
}

- (void)save {
	if (!self.botUserId)
		return;
	__weak typeof(self) weakSelf = self;
	self.formErrorText = nil;
	void (^completion)(TDError *) = ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.formErrorText = TGStr_Business_Error_CouldNotSaveBotSettings();
			[strongSelf refreshScreen];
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

- (void)confirmDisconnect {
	__weak typeof(self) weakSelf = self;
	[TGActionSheet confirmDestructiveWithTitle:TGStr_Business_DisconnectBotConfirmText()
							  destructiveTitle:TGStr_Business_DisconnectBot()
										fromRect:[self rectForRowWithIdentifier:@"section4_row1"] inView:self.tableView
									completion:^{
										__strong typeof(weakSelf) strongSelf = weakSelf;
										if (strongSelf)
											[strongSelf disconnect];
									}
									 cancelled:nil];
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
			[[[TGAlertView alloc] initWithTitle:TGStr_Business_Error_CouldNotDisconnectBot()
										 message:nil
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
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

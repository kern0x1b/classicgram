#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGBusinessConnectedBotViewController.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGContactsService.h"
#import "TGUserDisplayNameStore.h"
#import "TGBusinessBotSearchViewController.h"
#import "TGTheme.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"

typedef NS_ENUM(NSInteger, TGBCBSection) {
	TGBCBSectionBot = 0,
	TGBCBSectionRecipients,
	TGBCBSectionRights,
	TGBCBSectionCount,
};

@interface TGBusinessConnectedBotViewController ()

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
@property (nonatomic, assign) BOOL loaded;

@end

@implementation TGBusinessConnectedBotViewController

- (instancetype)init {
	self = [super initWithStyle:UITableViewStyleGrouped];
	if (self) {
		self.title = TGStr_ChatbotSetup_TitleItem();
		_rights = [NSMutableDictionary dictionary];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.tableView.backgroundColor = TGGroupedListBackground();
	self.navigationItem.rightBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Save() bold:YES
									   target:self
									   action:@selector(save)];
	self.navigationItem.rightBarButtonItem.enabled = NO;
	[self reload];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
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
	[TGBusinessService businessConnectedBotWithCompletion:^(NSDictionary *bot) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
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
		strongSelf.loaded = YES;
		strongSelf.navigationItem.rightBarButtonItem.enabled = strongSelf.botUserId != 0;
		[strongSelf.tableView reloadData];
	}];
}

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return TGBCBSectionCount + (self.botUserId ? 1 : 0);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	switch (section) {
		case TGBCBSectionBot:
			return 1;
		case TGBCBSectionRecipients:
			return 4;
		case TGBCBSectionRights:
			return (NSInteger)[self rightsList].count;
		default:
			return 1;
	}
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	if (section == TGBCBSectionRecipients)
		return TGStr_BusinessMessageSetup_RecipientsSectionHeader();
	if (section == TGBCBSectionRights)
		return TGStr_ChatbotSetup_PermissionsSectionHeader();
	return nil;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderViewWithTitle:title width:tableView.bounds.size.width];
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderHeightForTitle:title];
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
	if (section == TGBCBSectionBot)
		return TGStr_ChatbotSetup_Text();
	return nil;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
	return TGGroupedTableFooterHeight(tableView, [self tableView:tableView titleForFooterInSection:section]);
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	return TGGroupedTableFooterView(tableView, [self tableView:tableView titleForFooterInSection:section]);
}

- (UITableViewCell *)cellWithIdentifier:(NSString *)identifier style:(UITableViewCellStyle)style {
	UITableViewCell *cell = [self.tableView dequeueReusableCellWithIdentifier:identifier];
	if (!cell)
		cell = [[UITableViewCell alloc] initWithStyle:style reuseIdentifier:identifier];
	[[TGTheme shared] styleCell:cell];
	cell.textLabel.font = [UIFont systemFontOfSize:16];
	cell.accessoryView = nil;
	cell.accessoryType = UITableViewCellAccessoryNone;
	cell.selectionStyle = UITableViewCellSelectionStyleBlue;
	return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == TGBCBSectionBot) {
		UITableViewCell *cell = [self cellWithIdentifier:@"bot" style:UITableViewCellStyleValue1];
		cell.textLabel.text = TGStr_Business_Bot();
		cell.detailTextLabel.text = self.botName.length ? self.botName : TGStr_GroupInfo_SharedMediaNone();
		cell.detailTextLabel.textColor = [[TGTheme shared] cellDetailColour];
		cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
		return cell;
	}

	if (indexPath.section == TGBCBSectionRecipients) {
		UITableViewCell *cell = [self cellWithIdentifier:@"recipient" style:UITableViewCellStyleDefault];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		BOOL on = NO;
		switch (indexPath.row) {
			case 0:
				cell.textLabel.text = TGStr_BusinessMessageSetup_Recipients_CategoryExistingChats();
				on = self.recipientExistingChats;
				break;
			case 1:
				cell.textLabel.text = TGStr_BusinessMessageSetup_Recipients_CategoryNewChats();
				on = self.recipientNewChats;
				break;
			case 2:
				cell.textLabel.text = TGStr_BusinessMessageSetup_Recipients_CategoryContacts();
				on = self.recipientContacts;
				break;
			default:
				cell.textLabel.text = TGStr_BusinessMessageSetup_Recipients_CategoryNonContacts();
				on = self.recipientNonContacts;
				break;
		}
		UISwitch *toggle = [[UISwitch alloc] init];
		toggle.tag = 100 + indexPath.row;
		toggle.on = on;
		[toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
		return cell;
	}

	if (indexPath.section == TGBCBSectionRights) {
		NSArray *pair = [self rightsList][(NSUInteger)indexPath.row];
		UITableViewCell *cell = [self cellWithIdentifier:@"right" style:UITableViewCellStyleDefault];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		cell.textLabel.numberOfLines = 0;
		cell.textLabel.text = pair[1];
		UISwitch *toggle = [[UISwitch alloc] init];
		toggle.tag = 200 + indexPath.row;
		toggle.on = [self.rights[pair[0]] boolValue];
		[toggle addTarget:self action:@selector(rightSwitchChanged:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
		return cell;
	}

	UITableViewCell *cell = [self cellWithIdentifier:@"disconnect" style:UITableViewCellStyleDefault];
	[TGIcons actionButtonInCell:cell
						  title:TGStr_Business_DisconnectBot()
						   kind:TGActionButtonKindDestructive
						 target:self
						 action:@selector(confirmDisconnect)];
	return cell;
}

- (void)switchChanged:(UISwitch *)toggle {
	switch (toggle.tag - 100) {
		case 0:
			self.recipientExistingChats = toggle.on;
			break;
		case 1:
			self.recipientNewChats = toggle.on;
			break;
		case 2:
			self.recipientContacts = toggle.on;
			break;
		case 3:
			self.recipientNonContacts = toggle.on;
			break;
	}
}

- (void)rightSwitchChanged:(UISwitch *)toggle {
	NSArray *pair = [self rightsList][(NSUInteger)(toggle.tag - 200)];
	self.rights[pair[0]] = @(toggle.on);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section >= TGBCBSectionCount)
		return TGActionRowHeight();
	return 44;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if (indexPath.section == TGBCBSectionBot) {
		[self askForBotUsername];
		return;
	}
}

#pragma mark - bot picker

- (void)askForBotUsername {
	TGBusinessBotSearchViewController *search = [[TGBusinessBotSearchViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	search.onPick = ^(int64_t userId, NSString *name) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.botUserId = userId;
		strongSelf.botName = name;
		strongSelf.navigationItem.rightBarButtonItem.enabled = YES;
		[strongSelf.tableView reloadData];
	};
	[self.navigationController pushViewController:search animated:YES];
}

#pragma mark - save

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
	void (^completion)(BOOL) = ^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok) {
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
	[TGBusinessService deleteBusinessConnectedBotUserId:botUserId completion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok) {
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

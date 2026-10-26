#import "TGGroupedCaption.h"
#import "TGIcons.h"
#import "TGListBackground.h"
#import "TGBotVerificationViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBotService.h"
#import "TGContactsService.h"
#import "TGUserDisplayNameStore.h"
#import "TGTheme.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"

static const NSInteger kBotAlertTag = 1;
static const NSInteger kGrantTargetAlertTag = 2;
static const NSInteger kGrantDescriptionAlertTag = 3;
static const NSInteger kRevokeTargetAlertTag = 4;
static const NSInteger kRevokeConfirmAlertTag = 5;

@interface TGBotVerificationViewController () <UIAlertViewDelegate>

@property (nonatomic, assign) int64_t botUserId;
@property (nonatomic, copy) NSString *botName;
@property (nonatomic, assign) BOOL checked;
@property (nonatomic, strong) NSDictionary *parameters;
@property (nonatomic, assign) int64_t pendingTargetId;
@property (nonatomic, assign) BOOL pendingTargetIsChat;
@property (nonatomic, copy) NSString *pendingTargetDisplayName;

@end

@implementation TGBotVerificationViewController

- (instancetype)init {
	self = [super initWithStyle:UITableViewStyleGrouped];
	if (self)
		self.title = TGStr_BotVerification_ChooseChat();
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.tableView.backgroundColor = TGGroupedListBackground();
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	if (!self.botUserId || !self.checked)
		return 1;
	return 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == 0)
		return 1;
	if (section == 1)
		return 1;
	return 2;
}

- (NSString *)captionForSection:(NSInteger)section {
	if (section != 0)
		return nil;
	return TGStr_BotVerification_ChooseBotInfo();
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
	NSString *caption = [self captionForSection:section];
	if (!caption)
		return 12;
	return [[TGTheme shared] groupedCommentHeightForText:caption width:tableView.bounds.size.width];
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	NSString *caption = [self captionForSection:section];
	if (!caption)
		return nil;
	return [[TGTheme shared] groupedCommentViewWithText:caption width:tableView.bounds.size.width];
}

- (UITableViewCell *)cellWithIdentifier:(NSString *)identifier style:(UITableViewCellStyle)style {
	UITableViewCell *cell = [self.tableView dequeueReusableCellWithIdentifier:identifier];
	if (!cell)
		cell = [[UITableViewCell alloc] initWithStyle:style reuseIdentifier:identifier];
	[[TGTheme shared] styleCell:cell];
	cell.accessoryType = UITableViewCellAccessoryNone;
	cell.selectionStyle = UITableViewCellSelectionStyleBlue;
	return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 0) {
		UITableViewCell *cell = [self cellWithIdentifier:@"bot" style:UITableViewCellStyleValue1];
		cell.textLabel.text = TGStr_ChatbotSetup_BotSearchPlaceholder();
		cell.detailTextLabel.text = self.botName.length ? self.botName : TGStr_GroupInfo_SharedMediaNone();
		cell.detailTextLabel.textColor = [[TGTheme shared] cellDetailColour];
		cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
		return cell;
	}

	if (indexPath.section == 1) {
		UITableViewCell *cell = [self cellWithIdentifier:@"status" style:UITableViewCellStyleDefault];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		NSString *organizationName = [self.parameters[@"organizationName"] length]
			? self.parameters[@"organizationName"]
			: @"";
		cell.textLabel.text = TGStr_BotVerification_Verify_Placeholder(organizationName);
		return cell;
	}

	UITableViewCell *cell = [self cellWithIdentifier:@"action" style:UITableViewCellStyleDefault];
	cell.textLabel.textAlignment = NSTextAlignmentCenter;
	if (indexPath.row == 0) {
		[TGIcons actionButtonInCell:cell
							  title:TGStr_BotVerification_Verify_Verify()
							   kind:TGActionButtonKindNeutral
							 target:self
							 action:@selector(askForGrantTarget)];
	} else {
		[TGIcons actionButtonInCell:cell
							  title:TGStr_BotVerification_Remove_Remove()
							   kind:TGActionButtonKindDestructive
							 target:self
							 action:@selector(askForRevokeTarget)];
	}
	return cell;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 2)
		return TGActionRowHeight();
	return 44;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if (indexPath.section == 0) {
		[self askForBotUsername];
		return;
	}
}

#pragma mark - bot lookup

- (void)askForBotUsername {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_ChatbotSetup_BotSearchPlaceholder()
						 message:nil
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_Done(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = self.botName.length ? self.botName : @"";
	[alert textFieldAtIndex:0].placeholder = TGStr_ChatbotSetup_BotSearchPlaceholder();
	alert.tag = kBotAlertTag;
	[alert show];
}

- (void)askForGrantTarget {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_BotVerification_ChooseChat()
						 message:nil
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_Next(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].placeholder = TGStr_Profile_Username();
	alert.tag = kGrantTargetAlertTag;
	[alert show];
}

- (void)askForRevokeTarget {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_BotVerification_ChooseChat()
						 message:nil
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_BotVerification_Remove_Remove(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].placeholder = TGStr_Profile_Username();
	alert.tag = kRevokeTargetAlertTag;
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	NSString *text = [alertView textFieldAtIndex:0].text;

	if (alertView.tag == kBotAlertTag) {
		if (!text.length)
			return;
		[self resolveBotUsername:text];
		return;
	}

	if (alertView.tag == kGrantTargetAlertTag) {
		if (!text.length)
			return;
		__weak typeof(self) weakSelf = self;
		[TGBotService resolveBotVerificationTargetForUsername:text completion:^(BOOL found, BOOL isChat, int64_t targetId, NSString *displayName) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!found) {
				[strongSelf showAlert:TGStr_BotVerification_Resolve_ErrorNotFound()];
				return;
			}
			NSString *name = displayName.length ? displayName : text;
			strongSelf.pendingTargetId = targetId;
			strongSelf.pendingTargetIsChat = isChat;
			strongSelf.pendingTargetDisplayName = name;
			TGAlertView *ask = [TGAlertView alloc];
			ask = [ask initWithTitle:TGStr_BotVerification_Verify_Verify()
							 message:TGStr_BotVerification_Verify_Confirm_Text(name)
							delegate:strongSelf
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_BotVerification_Verify_Verify(), nil];
			ask.alertViewStyle = UIAlertViewStylePlainTextInput;
			[ask textFieldAtIndex:0].text = strongSelf.parameters[@"defaultCustomDescription"] ?: @"";
			ask.tag = kGrantDescriptionAlertTag;
			[ask show];
		}];
		return;
	}

	if (alertView.tag == kGrantDescriptionAlertTag) {
		int64_t targetId = self.pendingTargetId;
		BOOL targetIsChat = self.pendingTargetIsChat;
		NSString *targetName = self.pendingTargetDisplayName;
		self.pendingTargetId = 0;
		self.pendingTargetIsChat = NO;
		self.pendingTargetDisplayName = nil;
		if (!targetId)
			return;
		__weak typeof(self) weakSelf = self;
		[TGBotService grantBotVerification:self.botUserId
								 toTargetId:targetId
							   targetIsChat:targetIsChat
						  customDescription:text
								 completion:^(BOOL ok) {
									__strong typeof(weakSelf) strongSelf = weakSelf;
									if (!strongSelf)
										return;
									NSString *note = TGStr_Login_UnknownError();
									if (ok)
										note = TGStr_BotVerification_Added(targetName);
									[TGSnackbar showInView:strongSelf.view text:note seconds:2 onCommit:nil];
								}];
		return;
	}

	if (alertView.tag == kRevokeTargetAlertTag) {
		if (!text.length)
			return;
		__weak typeof(self) weakSelf = self;
		[TGBotService resolveBotVerificationTargetForUsername:text completion:^(BOOL found, BOOL isChat, int64_t targetId, NSString *displayName) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!found) {
				[strongSelf showAlert:TGStr_BotVerification_Resolve_ErrorNotFound()];
				return;
			}
			NSString *name = displayName.length ? displayName : text;
			strongSelf.pendingTargetId = targetId;
			strongSelf.pendingTargetIsChat = isChat;
			strongSelf.pendingTargetDisplayName = name;
			TGAlertView *confirm = [TGAlertView alloc];
			confirm = [confirm initWithTitle:TGStr_BotVerification_Remove_Remove()
									 message:TGStr_BotVerification_Remove_Confirm_Text(name)
									delegate:strongSelf
						   cancelButtonTitle:TGStr_Common_Cancel()
						   otherButtonTitles:TGStr_BotVerification_Remove_Remove(), nil];
			confirm.tag = kRevokeConfirmAlertTag;
			[confirm show];
		}];
		return;
	}

	if (alertView.tag == kRevokeConfirmAlertTag) {
		int64_t targetId = self.pendingTargetId;
		BOOL targetIsChat = self.pendingTargetIsChat;
		NSString *targetName = self.pendingTargetDisplayName;
		self.pendingTargetId = 0;
		self.pendingTargetIsChat = NO;
		self.pendingTargetDisplayName = nil;
		if (!targetId)
			return;
		__weak typeof(self) weakSelf = self;
		[TGBotService revokeBotVerification:self.botUserId
								fromTargetId:targetId
								targetIsChat:targetIsChat
								  completion:^(BOOL ok) {
									 __strong typeof(weakSelf) innerSelf = weakSelf;
									 if (!innerSelf)
										 return;
									 NSString *note = TGStr_Login_UnknownError();
									 if (ok)
										 note = TGStr_BotVerification_Removed(targetName);
									 [TGSnackbar showInView:innerSelf.view text:note seconds:2 onCommit:nil];
								 }];
	}
}

- (void)resolveBotUsername:(NSString *)username {
	__weak typeof(self) weakSelf = self;
	[TGContactsService userIdForUsername:username completion:^(int64_t userId, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (failed) {
			[strongSelf showAlert:TGStr_ChatbotSetup_BotLookupFailed()];
			return;
		}
		if (!userId) {
			[strongSelf showAlert:TGStr_ChatbotSetup_BotNotFoundStatus()];
			return;
		}
		strongSelf.botUserId = userId;
		strongSelf.botName = [TGUserDisplayNameStore nameForUserId:userId];
		strongSelf.checked = NO;
		strongSelf.parameters = nil;
		[strongSelf.tableView reloadData];
		[TGBotService botVerificationParametersForBotUserId:userId completion:^(NSDictionary *parameters) {
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf || innerSelf.botUserId != userId)
				return;
			if (!parameters.count) {
				innerSelf.botUserId = 0;
				innerSelf.botName = nil;
				innerSelf.checked = NO;
				innerSelf.parameters = nil;
				[innerSelf.tableView reloadData];
				[innerSelf showAlert:TGStr_BotVerification_Resolve_ErrorNotVerifier()];
				return;
			}
			innerSelf.checked = YES;
			innerSelf.parameters = parameters;
			[innerSelf.tableView reloadData];
		}];
	}];
}

- (void)showAlert:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

@end

#import "TDCheckChatUsernameResult.h"
#import "TDError.h"
#import "TGGroupPublicLinkViewController.h"
#import "TGGroupPublicLinkScreen.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Groups.h"
#import "TGAlertView.h"
#import "TGGroupMembersViewControllerInternal.h"

@interface TGGroupPublicLinkViewController () <TGGroupPublicLinkScreenSource> {
	int64_t _chatId;
}
@property (nonatomic, copy) NSString *linkName;
@property (nonatomic, copy) NSString *statusText;
@property (nonatomic, copy) NSString *existingUsername;
@property (nonatomic, copy) NSString *checkedUsername;
@property (nonatomic, assign) BOOL channel;
@property (nonatomic, assign) BOOL checkOk;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, assign) NSInteger checkGeneration;
@property (nonatomic, strong) NSArray *publicChats;
@end

@implementation TGGroupPublicLinkViewController

- (id)initWithChatId:(int64_t)chatId username:(NSString *)username isChannel:(BOOL)isChannel {
	__block __weak TGGroupPublicLinkViewController *source = nil;
	self = [super initWithBuilder:^{ return TGGroupPublicLinkScreenBuild(source); } style:TGGroupPublicLinkScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	self.channel = isChannel;
	self.existingUsername = username.length ? username : nil;
	_linkName = self.existingUsername ?: @"";
	self.publicChats = [NSArray array];
	self.statusText = [self helpText];
	return self;
}

- (NSString *)helpText {
	return self.channel
		? TGStr_Channel_Username_CreatePublicLinkHelp()
		: TGStr_Group_Username_CreatePublicLinkHelp();
}

- (BOOL)hasExistingUsername {
	return self.existingUsername.length > 0;
}

- (BOOL)hasPublicChats {
	return self.publicChats.count > 0;
}

- (BOOL)isAvailable {
	return self.checkOk;
}

- (BOOL)canSave {
	return self.checkOk && !self.saving;
}

- (void)setLinkName:(NSString *)name {
	_linkName = [name copy];
	self.checkOk = NO;
	self.checkedUsername = nil;
	if (name.length == 0)
		self.statusText = [self helpText];
	else if (name.length < 5)
		self.statusText = self.channel ? TGStr_Channel_Username_InvalidTooShort() : TGStr_Group_Username_InvalidTooShort();
	else
		self.statusText = TGStr_CreateBot_UsernameStatus_Checking();
	[self refreshScreen];
}

- (void)runCheck {
	NSString *name = self.linkName;
	if (name.length < 5)
		return;
	self.checkGeneration++;
	NSInteger generation = self.checkGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] checkGroupUsername:name
								  forChat:_chatId
							   completion:^(TDCheckChatUsernameResult *result, TDError *error) {
								   TGGroupPublicLinkViewController *strongSelf = weakSelf;
								   if (!strongSelf || strongSelf.checkGeneration != generation)
									   return;
								   [strongSelf handleCheckResult:result error:error forName:name];
							   }];
}

- (void)handleCheckResult:(TDCheckChatUsernameResult *)result error:(TDError *)error forName:(NSString *)name {
	TDCheckChatUsernameResultKind kind = error ? TDCheckChatUsernameResultKindUnknown : result.kind;
	if (![name isEqualToString:self.linkName])
		return;
	if (kind == TDCheckChatUsernameResultKindCheckChatUsernameResultOk) {
		self.checkOk = YES;
		self.checkedUsername = name;
		self.statusText = TGStr_Channel_Username_UsernameIsAvailable(name);
		[self refreshScreen];
		return;
	}
	if (kind == TDCheckChatUsernameResultKindCheckChatUsernameResultPublicChatsTooMany) {
		self.statusText = TGStr_Group_Username_RemoveExistingUsernamesInfo();
		[self refreshScreen];
		[self loadCreatedPublicChats];
		return;
	}
	if (kind == TDCheckChatUsernameResultKindCheckChatUsernameResultPublicGroupsUnavailable) {
		self.statusText = TGStr_Group_PublicLink_PublicGroupsUnavailable();
		[self refreshScreen];
		return;
	}
	NSString *text = TGStr_Group_PublicLink_NotAvailable();
	if (kind == TDCheckChatUsernameResultKindCheckChatUsernameResultUsernameOccupied)
		text = TGStr_Channel_Username_InvalidTaken();
	else if (kind == TDCheckChatUsernameResultKindCheckChatUsernameResultUsernameInvalid)
		text = TGStr_Channel_Username_InvalidCharacters();
	else if (kind == TDCheckChatUsernameResultKindCheckChatUsernameResultUsernamePurchasable)
		text = TGStr_EditProfile_UsernameHintPurchasable();
	else if (kind == TDCheckChatUsernameResultKindUnknown)
		text = TGStr_Group_PublicLink_CheckError();
	self.statusText = text;
	[self refreshScreen];
}

- (void)loadCreatedPublicChats {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] createdPublicChatsWithCompletion:^(NSArray *chats, TDError *error) {
		TGGroupPublicLinkViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		NSArray *list = [chats isKindOfClass:NSArray.class] ? chats : [NSArray array];
		if (list.count == 0)
			return;
		strongSelf.publicChats = list;
		[strongSelf.tableView endEditing:YES];
		[strongSelf refreshScreen];
	}];
}

- (NSArray *)publicChatRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	[self.publicChats enumerateObjectsUsingBlock:^(id entry, NSUInteger index, BOOL *stop) {
		NSDictionary *chat = [entry isKindOfClass:NSDictionary.class] ? entry : nil;
		NSString *title = chat ? TGMembersString(chat, @"title") : @"";
		NSString *identifier = [NSString stringWithFormat:@"chat.%lu", (unsigned long)index];
		[rows addObject:[[TGTableRow valueRowWithIdentifier:identifier title:title detail:nil copyable:NO]
			tappedWith:^{
				[weakSelf confirmRevokeUsernameForOtherChatAtRow:(NSInteger)index];
			}]];
	}];
	return rows;
}

- (void)removePublicLink {
	[self.tableView endEditing:YES];
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil
						 message:TGStr_GroupInfo_RemovePublicLinkConfirmation()
			   cancelButtonTitle:TGStr_Common_Cancel()
				   okButtonTitle:TGStr_Appearance_RemoveTheme()
				 completionBlock:^(bool okPressed) {
					 TGGroupPublicLinkViewController *strongSelf = weakSelf;
					 if (!strongSelf)
						 return;
					 if (okPressed)
						 [strongSelf applyUsername:@""];
				 }];
	[alert show];
}

- (void)confirmRevokeUsernameForOtherChatAtRow:(NSInteger)row {
	if (row < 0 || row >= (NSInteger)self.publicChats.count)
		return;
	id entry = [self.publicChats objectAtIndex:(NSUInteger)row];
	NSDictionary *chat = [entry isKindOfClass:NSDictionary.class] ? entry : nil;
	int64_t otherChatId = [chat[@"id"] longLongValue];
	if (!otherChatId)
		return;
	NSString *title = TGMembersString(chat, @"title");

	[self.tableView endEditing:YES];
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil
						 message:TGStr_Group_PublicLink_RevokeOtherLinkConfirmation(title.length ? title : @"")
			   cancelButtonTitle:TGStr_Common_Cancel()
				   okButtonTitle:TGStr_Appearance_RemoveTheme()
				 completionBlock:^(bool okPressed) {
					 TGGroupPublicLinkViewController *strongSelf = weakSelf;
					 if (!strongSelf || !okPressed)
						 return;
					 [strongSelf revokeUsernameForOtherChat:otherChatId atRow:row];
				 }];
	[alert show];
}

- (void)revokeUsernameForOtherChat:(int64_t)otherChatId atRow:(NSInteger)row {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setGroupChat:otherChatId username:@"" completion:^(TDError *error) {
		TGGroupPublicLinkViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[[[UIAlertView alloc] initWithTitle:nil
										message:TGStr_Login_UnknownError()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		NSMutableArray *chats = [strongSelf.publicChats mutableCopy];
		if (row >= 0 && row < (NSInteger)chats.count)
			[chats removeObjectAtIndex:(NSUInteger)row];
		strongSelf.publicChats = chats;
		if (strongSelf.linkName.length >= 5) {
			strongSelf.statusText = TGStr_CreateBot_UsernameStatus_Checking();
			[strongSelf refreshScreen];
			[strongSelf runCheck];
		} else {
			[strongSelf refreshScreen];
		}
	}];
}

- (void)save {
	if (!self.canSave || !self.checkedUsername.length)
		return;
	[self applyUsername:self.checkedUsername];
}

- (void)applyUsername:(NSString *)username {
	if (self.saving)
		return;
	self.saving = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setGroupChat:_chatId username:username completion:^(TDError *error) {
		TGGroupPublicLinkViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		if (error) {
			[strongSelf refreshScreen];
			[[[UIAlertView alloc] initWithTitle:nil
										message:TGStr_Login_UnknownError()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		if (strongSelf.onChanged)
			strongSelf.onChanged();
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

@end

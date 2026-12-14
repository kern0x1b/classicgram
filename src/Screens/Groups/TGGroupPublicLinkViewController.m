#import "TDLib.h"
#import "TGGroupPublicLinkViewController.h"
#import "TGGroupPublicLinkListBridge.h"
#import "TGGroupPublicLinkModels.h"
#import "TGPublicChatRowModel.h"
#import "TGPublicChatEntry.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Groups.h"
#import "TGGroupService.h"
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGGroupMembersViewControllerInternal.h"
#import "TGChatService.h"

@interface TGGroupPublicLinkViewController () <TGGroupPublicLinkListHandler> {
	int64_t _chatId;
}
@property (nonatomic, strong) TGGroupPublicLinkListBridge *list;
@property (nonatomic, copy) NSString *linkName;
@property (nonatomic, copy) NSString *statusText;
@property (nonatomic, copy) NSString *existingUsername;
@property (nonatomic, copy) NSString *checkedUsername;
@property (nonatomic, assign) BOOL channel;
@property (nonatomic, assign) BOOL checkOk;
@property (nonatomic, assign) BOOL statusFailed;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, assign) NSInteger checkGeneration;
@property (nonatomic, strong) NSArray *publicChats;
@end

@implementation TGGroupPublicLinkViewController

- (id)initWithChatId:(int64_t)chatId username:(NSString *)username isChannel:(BOOL)isChannel {
	TGGroupPublicLinkListBridge *list = [[TGGroupPublicLinkListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
	_chatId = chatId;
	self.channel = isChannel;
	self.existingUsername = username.length ? username : nil;
	_linkName = self.existingUsername;
	self.publicChats = [NSArray array];
	self.statusText = [self helpText];
	return self;
}

- (NSArray *)publicChatModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.publicChats.count];
	for (TGPublicChatEntry *entry in self.publicChats)
		[models addObject:[TGPublicChatRowModel modelWithChat:entry]];
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGGroupPublicLinkModels *container, NSError *error))completion {
	TGGroupPublicLinkModels *container = [[TGGroupPublicLinkModels alloc] init];
	container.models = [self publicChatModels];
	completion(container, nil);
}

- (void)selectModel:(TGPublicChatRowModel *)model {
	NSUInteger row = [self.publicChats indexOfObjectPassingTest:^BOOL(id entry, NSUInteger index, BOOL *stop) {
		return [entry isKindOfClass:[NSDictionary class]] && [entry[@"id"] longLongValue] == model.chatId;
	}];
	if (row == NSNotFound)
		return;
	[self confirmRevokeUsernameForOtherChatAtRow:(NSInteger)row];
}

- (NSString *)prefixText {
	return @"t.me/";
}

- (NSString *)chatDetail {
	return nil;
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
	self.statusFailed = NO;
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
	[TGGroupService checkChatUsernameWithChatId:_chatId username:(name ?: @"") completion:^(TDCheckChatUsernameResult *result, TDError *error) {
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
	self.statusFailed = NO;
	if (kind ==TDCheckChatUsernameResultKindCheckChatUsernameResultOk) {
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
	[TGChatService createdPublicChatsWithCompletion:^(NSArray<TGPublicChatEntry *> *chats, TDError *error) {
		TGGroupPublicLinkViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		NSArray *list = [chats isKindOfClass:NSArray.class] ? chats : [NSArray array];
		if (list.count == 0)
			return;
		strongSelf.publicChats = list;
		[strongSelf.tableView endEditing:YES];
		[strongSelf refreshModels];
	}];
}

- (void)refreshModels {
	self.list.models = [self publicChatModels];
	[self refreshScreen];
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
	TGPublicChatEntry *chat = [self.publicChats objectAtIndex:(NSUInteger)row];
	int64_t otherChatId = chat.chatId;
	if (!otherChatId)
		return;
	NSString *title = chat.title;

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
	[TGGroupService setUsername:@"" forChatId:otherChatId completion:^(TDOk *result, TDError *error) {
		TGGroupPublicLinkViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Group_PublicLink() message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		NSMutableArray *chats = [strongSelf.publicChats mutableCopy];
		if (row >= 0 && row < (NSInteger)chats.count)
			[chats removeObjectAtIndex:(NSUInteger)row];
		strongSelf.publicChats = chats;
		if (strongSelf.linkName.length >= 5) {
			strongSelf.statusText = TGStr_CreateBot_UsernameStatus_Checking();
			[strongSelf refreshModels];
			[strongSelf runCheck];
		} else {
			[strongSelf refreshModels];
		}
	}];
}

- (void)showFormError:(TDError *)error {
	self.checkOk = NO;
	self.checkedUsername = nil;
	self.statusFailed = YES;
	self.statusText = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
	[self refreshScreen];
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
	[TGGroupService setUsername:username forChatId:_chatId completion:^(TDOk *result, TDError *error) {
		TGGroupPublicLinkViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		if (error) {
			[strongSelf refreshScreen];
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Group_PublicLink() message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		if (strongSelf.onChanged)
			strongSelf.onChanged();
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

@end

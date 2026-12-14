#import "TDError.h"
#import "TGSupergroupUsernamesViewController.h"
#import "TGSupergroupUsernamesListBridge.h"
#import "TGSupergroupUsernamesModels.h"
#import "TGSupergroupUsernameFields.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGGroupService.h"
#import "TGFriendlyError.h"
#import "TGSectionHeaderTitle.h"
#import "TGStrings.h"

@interface TGSupergroupUsernamesViewController () <TGSupergroupUsernamesListHandler>
@property (nonatomic, strong) TGSupergroupUsernamesListBridge *list;
@property (nonatomic, strong) TGActionSheet *usernameSheet;
@end

@implementation TGSupergroupUsernamesViewController

- (id)initWithChatId:(int64_t)chatId
	  activeUsernames:(NSArray *)active
	disabledUsernames:(NSArray *)disabled
	 editableUsername:(NSString *)editableUsername {
	TGSupergroupUsernamesListBridge *list = [[TGSupergroupUsernamesListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	self.chatId = chatId;
	self.active = [NSMutableArray arrayWithArray:active];
	self.disabled = [NSMutableArray arrayWithArray:disabled];
	self.editableUsername = editableUsername.length ? editableUsername : nil;
	return self;
}

- (NSArray *)modelsForUsernames:(NSArray *)usernames active:(BOOL)active {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:usernames.count];
	NSUInteger index = 0;
	for (NSString *username in usernames) {
		BOOL editable = active && self.editableUsername.length && [username isEqualToString:self.editableUsername];
		[models addObject:@{@"username": username, @"editable": @(editable), @"position": @(index)}];
		index++;
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGSupergroupUsernamesModels *container, NSError *error))completion {
	TGSupergroupUsernamesModels *container = [[TGSupergroupUsernamesModels alloc] init];
	container.active = [self modelsForUsernames:self.active active:YES];
	container.disabled = [self modelsForUsernames:self.disabled active:NO];
	completion(container, nil);
}

- (NSString *)activeHeader {
	return TGSectionHeaderTitle(TGStr_Username_SectionActive(), (NSInteger)self.active.count);
}

- (NSString *)disabledHeader {
	return TGSectionHeaderTitle(TGStr_Username_SectionDisabled(), (NSInteger)self.disabled.count);
}

- (BOOL)hasDisabled {
	return self.disabled.count > 0;
}

- (void)selectActiveModel:(NSDictionary *)model {
	NSString *username = [model objectForKey:@"username"];
	if (![username isKindOfClass:[NSString class]] || !username.length)
		return;
	NSInteger row = [[model objectForKey:@"position"] integerValue];
	[self showActionsForActiveUsername:username atRow:row];
}

- (void)selectDisabledModel:(NSDictionary *)model {
	NSString *username = [model objectForKey:@"username"];
	if (![username isKindOfClass:[NSString class]] || !username.length)
		return;
	[self enableUsername:username];
}

- (void)showActionsForActiveUsername:(NSString *)username atRow:(NSInteger)row {
	if (self.busy)
		return;
	BOOL isEditable = self.editableUsername.length && [username isEqualToString:self.editableUsername];
	NSMutableArray *actions = [NSMutableArray array];
	if (row > 0)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Username_MoveToTopAction() action:@"top"]];
	if (!isEditable)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Username_DisableAction() action:@"disable"]];
	if (!actions.count)
		return;
	[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel()
														   action:@"cancel"
															 type:TGActionSheetActionTypeCancel]];
	__weak typeof(self) weakSelf = self;
	self.usernameSheet = [[TGActionSheet alloc] initWithTitle:[NSString stringWithFormat:@"@%@", username]
													  actions:actions
												  actionBlock:^(id target, NSString *action) {
													  if ([action isEqualToString:@"top"])
														  [weakSelf promoteUsername:username];
													  else if ([action isEqualToString:@"disable"])
														  [weakSelf disableUsername:username];
												  }
												   target:self];
	UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]];
	[self.usernameSheet tg_showFromRect:cell.frame inView:self.tableView];
}

- (void)promoteUsername:(NSString *)username {
	NSMutableArray *reordered = [NSMutableArray arrayWithObject:username];
	for (NSString *existing in self.active) {
		if (![existing isEqualToString:username])
			[reordered addObject:existing];
	}
	[self applyReorder:reordered];
}

- (void)disableUsername:(NSString *)username {
	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGGroupService setUsername:username active:NO forChatId:self.chatId completion:^(TDOk *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf showFailure:TGFriendlyErrorText(error.message, TGStr_Username_DisableFailed())];
			return;
		}
		[strongSelf.active removeObject:username];
		if (![strongSelf.disabled containsObject:username])
			[strongSelf.disabled addObject:username];
		[strongSelf reloadAndNotify];
	}];
}

- (void)enableUsername:(NSString *)username {
	if (self.busy)
		return;
	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGGroupService setUsername:username active:YES forChatId:self.chatId completion:^(TDOk *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf showFailure:TGFriendlyErrorText(error.message, TGStr_Username_EnableFailed())];
			return;
		}
		[strongSelf.disabled removeObject:username];
		if (![strongSelf.active containsObject:username])
			[strongSelf.active addObject:username];
		[strongSelf reloadAndNotify];
	}];
}

- (void)applyReorder:(NSArray *)order {
	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGGroupService reorderUsernames:order forChatId:self.chatId completion:^(TDOk *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf showFailure:TGFriendlyErrorText(error.message, TGStr_Username_ReorderFailed())];
			return;
		}
		strongSelf.active = [NSMutableArray arrayWithArray:order];
		[strongSelf reloadAndNotify];
	}];
}

- (void)reloadAndNotify {
	self.list.activeModels = [self modelsForUsernames:self.active active:YES];
	self.list.disabledModels = [self modelsForUsernames:self.disabled active:NO];
	[self refreshScreen];
	if (self.onChanged)
		self.onChanged([self.active copy], [self.disabled copy]);
}

- (void)showFailure:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil message:message cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

@end

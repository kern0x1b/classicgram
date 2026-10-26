#import "TGSupergroupUsernamesViewController.h"
#import "TGSupergroupUsernamesScreen.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGClient+Groups.h"
#import "TGFriendlyError.h"
#import "TGSectionHeaderTitle.h"
#import "TGStrings.h"
#import "TGTableRow.h"

@interface TGSupergroupUsernamesViewController () <TGSupergroupUsernamesScreenSource>
@property (nonatomic, strong) TGActionSheet *usernameSheet;
@end

@implementation TGSupergroupUsernamesViewController

- (id)initWithChatId:(int64_t)chatId
	  activeUsernames:(NSArray *)active
	disabledUsernames:(NSArray *)disabled
	 editableUsername:(NSString *)editableUsername {
	__block __weak TGSupergroupUsernamesViewController *source = nil;
	self = [super initWithBuilder:^{ return TGSupergroupUsernamesScreenBuild(source); }];
	if (!self)
		return nil;
	source = self;
	self.chatId = chatId;
	self.active = [NSMutableArray arrayWithArray:
			[active isKindOfClass:[NSArray class]] ? active : @[]];
	self.disabled = [NSMutableArray arrayWithArray:
			[disabled isKindOfClass:[NSArray class]] ? disabled : @[]];
	self.editableUsername = editableUsername.length ? editableUsername : nil;
	return self;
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

- (NSArray *)activeRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (NSString *username in self.active) {
		NSString *name = username;
		NSInteger row = index;
		TGTableRow *tableRow = [TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"active_%ld", (long)index]
														   title:[NSString stringWithFormat:@"@%@", name]
															tone:TGTableRowToneNormal
														  action:^{
															  [weakSelf showActionsForActiveUsername:name atRow:row];
														  }];
		if (self.editableUsername.length && [name isEqualToString:self.editableUsername])
			tableRow.detail = TGStr_GroupInfo_PublicLink();
		[rows addObject:tableRow];
		index++;
	}
	return rows;
}

- (NSArray *)disabledRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (NSString *username in self.disabled) {
		NSString *name = username;
		[rows addObject:[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"disabled_%ld", (long)index]
													title:[NSString stringWithFormat:@"@%@", name]
													 tone:TGTableRowToneNormal
												   action:^{
													   [weakSelf enableUsername:name];
												   }]];
		index++;
	}
	return rows;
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
	[[TGClient shared] setGroupChat:self.chatId username:username active:NO completion:^(BOOL ok, NSString *errorMessage) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.busy = NO;
		if (!ok) {
			[strongSelf showFailure:TGFriendlyErrorText(errorMessage, TGStr_Username_DisableFailed())];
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
	[[TGClient shared] setGroupChat:self.chatId username:username active:YES completion:^(BOOL ok, NSString *errorMessage) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.busy = NO;
		if (!ok) {
			[strongSelf showFailure:TGFriendlyErrorText(errorMessage, TGStr_Username_EnableFailed())];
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
	[[TGClient shared] reorderUsernames:order forGroup:self.chatId completion:^(BOOL ok, NSString *errorMessage) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.busy = NO;
		if (!ok) {
			[strongSelf showFailure:TGFriendlyErrorText(errorMessage, TGStr_Username_ReorderFailed())];
			return;
		}
		strongSelf.active = [NSMutableArray arrayWithArray:order];
		[strongSelf reloadAndNotify];
	}];
}

- (void)reloadAndNotify {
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

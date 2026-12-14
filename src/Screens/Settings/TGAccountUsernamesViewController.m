#import "TGAccountUsernamesViewController.h"
#import "TGAccountUsernamesListBridge.h"
#import "TGAccountUsernamesModels.h"
#import "TGAccountUsernameFields.h"
#import "TDError.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGAccountInfoService.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"

@interface TGAccountUsernamesViewController () <TGAccountUsernamesListHandler>
@property (nonatomic, strong) TGAccountUsernamesListBridge *list;
@property (nonatomic, strong) TGActionSheet *usernameSheet;
@end

@implementation TGAccountUsernamesViewController

- (id)initWithActiveUsernames:(NSArray *)active
			disabledUsernames:(NSArray *)disabled
			 editableUsername:(NSString *)editableUsername {
	TGAccountUsernamesListBridge *list = [[TGAccountUsernamesListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	self.active = [NSMutableArray arrayWithArray:active];
	self.disabled = [NSMutableArray arrayWithArray:disabled];
	self.editableUsername = editableUsername.length ? editableUsername : nil;
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGAccountUsernamesModels *container, NSError *error))completion {
	TGAccountUsernamesModels *container = [[TGAccountUsernamesModels alloc] init];
	container.active = self.active;
	container.disabled = self.disabled;
	completion(container, nil);
}

- (NSString *)activeHeader {
	return TGUsernameActiveHeader(self.list.activeModels.count);
}

- (NSString *)disabledHeader {
	return TGUsernameDisabledHeader(self.list.disabledModels.count);
}

- (BOOL)hasDisabled {
	return self.list.disabledModels.count > 0;
}

- (void)selectActiveModel:(NSString *)model {
	NSUInteger row = [self.active indexOfObject:model];
	if (row == NSNotFound)
		return;
	[self showActionsForActiveUsername:model atRow:(NSInteger)row];
}

- (void)selectDisabledModel:(NSString *)model {
	[self enableUsername:model];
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
	[TGAccountInfoService toggleUsername:username isActive:NO completion:^(__unused TDOk *ok, TDError *error) {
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
	[TGAccountInfoService toggleUsername:username isActive:YES completion:^(__unused TDOk *ok, TDError *error) {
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
	[TGAccountInfoService reorderActiveUsernames:order completion:^(__unused TDOk *ok, TDError *error) {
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
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refreshScreen];
		if (strongSelf.onChanged)
			strongSelf.onChanged([strongSelf.active copy], [strongSelf.disabled copy]);
	}];
}

- (void)showFailure:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil message:message cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

@end

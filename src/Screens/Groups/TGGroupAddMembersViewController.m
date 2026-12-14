#import "TDUser.h"
#import "TDError.h"
#import "TGGroupAddMembersViewController.h"
#import "TGGroupAddMembersListBridge.h"
#import "TGGroupAddMembersModels.h"
#import "TGGroupAddMembersFields.h"
#import "TGMemberPickerStatusText.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Groups.h"
#import "TGClient+Contacts.h"
#import "TGAlertView.h"
#import "TGGroupMembersViewControllerInternal.h"
#import "TGGroupInviteLinkOffer.h"
#import "TGContactsService.h"
#import "TGGroupService.h"

@interface TGGroupAddMembersViewController () <TGGroupAddMembersListHandler> {
	int64_t _chatId;
}

@property (nonatomic, strong) TGGroupAddMembersListBridge *list;
@property (nonatomic, strong) NSMutableArray *picked;
@property (nonatomic, strong) NSMutableDictionary *pickedNames;
@property (nonatomic, copy) NSString *searchText;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, assign) BOOL searching;
@property (nonatomic, assign) BOOL searchFailed;
@property (nonatomic, assign) BOOL adding;

@end

@implementation TGGroupAddMembersViewController

- (id)initWithChatId:(int64_t)chatId {
	TGGroupAddMembersListBridge *list = [[TGGroupAddMembersListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_chatId = chatId;
	self.list = list;
	list.handler = self;
	self.picked = [NSMutableArray array];
	self.pickedNames = [NSMutableDictionary dictionary];
	self.searchText = @"";
	return self;
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		TGGroupAddMembersViewController *strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
	}];
}

- (void)loadModelsWithCompletion:(void (^)(TGGroupAddMembersModels *container, NSError *error))completion {
	self.generation++;
	NSInteger generation = self.generation;
	self.searching = YES;
	[self refreshScreen];
	NSString *query = self.searchText;
	__weak typeof(self) weakSelf = self;
	[TGContactsService searchContacts:query limit:kMemberPageSize
						   completion:^(NSArray *users, TDError *error) {
							   TGGroupAddMembersViewController *strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   if (strongSelf.generation != generation) {
								   TGGroupAddMembersModels *container = [[TGGroupAddMembersModels alloc] init];
								   container.models = strongSelf.list.models ?: [NSArray array];
								   completion(container, nil);
								   return;
							   }
							   strongSelf.searching = NO;
							   NSArray *result = [users isKindOfClass:NSArray.class] ? users : [NSArray array];
							   strongSelf.searchFailed = error != nil;
							   TGGroupAddMembersModels *container = [[TGGroupAddMembersModels alloc] init];
							   container.models = result;
							   completion(container, nil);
						   }];
}

- (BOOL)isSearching {
	return self.searching;
}

- (BOOL)canAdd {
	return self.picked.count != 0 && !self.adding;
}

- (NSString *)statusText {
	NSString *text = TGMemberPickerStatusText(self.searchFailed, (NSUInteger)self.list.models.count);
	return text.length ? text : nil;
}

- (void)setSearchText:(NSString *)text {
	_searchText = [text copy];
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(runDelayedSearch) object:nil];
	[self performSelector:@selector(runDelayedSearch) withObject:nil afterDelay:0.3f];
}

- (void)runDelayedSearch {
	[self reload];
}

- (BOOL)isSelectedModel:(TDUser *)model {
	int64_t userId = model.identifier;
	if (userId == 0)
		return NO;
	return [self.picked containsObject:[NSNumber numberWithLongLong:userId]];
}

- (void)selectModel:(TDUser *)model {
	int64_t userId = model.identifier;
	if (userId == 0)
		return;
	NSNumber *key = [NSNumber numberWithLongLong:userId];
	if ([self.picked containsObject:key]) {
		[self.picked removeObject:key];
		[self.pickedNames removeObjectForKey:key];
	} else {
		[self.picked addObject:key];
		[self.pickedNames setObject:TGGroupAddMembersName(model) forKey:key];
	}
	[self refreshScreen];
}

- (void)addPicked {
	if (self.adding || self.picked.count == 0)
		return;
	self.adding = YES;
	[self refreshScreen];
	[self.view endEditing:YES];

	NSArray *ids = [self.picked copy];
	__weak typeof(self) weakSelf = self;
	[TGGroupService addMembers:ids toGroup:_chatId completion:^(NSArray *failedUserIds, TDError *error) {
		TGGroupAddMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.adding = NO;

		if (error) {
			[strongSelf refreshScreen];
			[[[TGAlertView alloc] initWithTitle:nil message:error.message cancelButtonTitle:TGStr_Common_OK()
										  okButtonTitle:nil
									completionBlock:nil] show];
			return;
		}
		NSArray *failed = [failedUserIds isKindOfClass:NSArray.class]
			? failedUserIds
			: [NSArray array];
		if (failed.count < ids.count && strongSelf.onAdded)
			strongSelf.onAdded();
		if (failed.count == 0) {
			[strongSelf.navigationController popViewControllerAnimated:YES];
			return;
		}
		TGOfferInviteLinkToRestrictedUsers(strongSelf, strongSelf->_chatId, failed, strongSelf.pickedNames, ^{
			TGGroupAddMembersViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			[innerSelf.navigationController popViewControllerAnimated:YES];
		});
	}];
}

@end

#import "TGGroupAddMembersViewController.h"
#import "TGGroupAddMembersScreen.h"
#import "TGTableRow.h"
#import "TGMemberPickerStatusText.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Groups.h"
#import "TGClient+Contacts.h"
#import "TGAlertView.h"
#import "TGGroupMembersViewControllerInternal.h"
#import "TGGroupInviteLinkOffer.h"

@interface TGGroupAddMembersViewController () <TGGroupAddMembersScreenSource> {
	int64_t _chatId;
}

@property (nonatomic, strong) NSArray *users;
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
	__block __weak TGGroupAddMembersViewController *source = nil;
	self = [super initWithBuilder:^{ return TGGroupAddMembersScreenBuild(source); } style:TGGroupAddMembersScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	self.picked = [NSMutableArray array];
	self.pickedNames = [NSMutableDictionary dictionary];
	self.users = [NSArray array];
	self.searchText = @"";
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self runSearchWithQuery:@""];
}

- (BOOL)isSearching {
	return self.searching;
}

- (BOOL)canAdd {
	return self.picked.count != 0 && !self.adding;
}

- (NSString *)statusText {
	NSString *text = TGMemberPickerStatusText(self.searchFailed, (NSUInteger)self.users.count);
	return text.length ? text : nil;
}

- (void)setSearchText:(NSString *)text {
	_searchText = [text copy] ?: @"";
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(runDelayedSearch) object:nil];
	[self performSelector:@selector(runDelayedSearch) withObject:nil afterDelay:0.3f];
}

- (void)runDelayedSearch {
	[self runSearchWithQuery:self.searchText ?: @""];
}

- (void)runSearchWithQuery:(NSString *)query {
	self.generation++;
	NSInteger generation = self.generation;
	self.searching = YES;
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] searchContacts:query ?: @"" limit:kMemberPageSize
						   completion:^(NSArray *users, TDError *error) {
							   TGGroupAddMembersViewController *strongSelf = weakSelf;
							   if (!strongSelf || strongSelf.generation != generation)
								   return;
							   strongSelf.searching = NO;
							   strongSelf.users = [users isKindOfClass:NSArray.class] ? users : [NSArray array];
							   strongSelf.searchFailed = error != nil;
							   [strongSelf refreshScreen];
						   }];
}

- (NSString *)nameOfUser:(NSDictionary *)user {
	NSString *first = TGMembersString(user, @"first_name");
	NSString *last = TGMembersString(user, @"last_name");
	NSString *name = last.length
		? (first.length ? [NSString stringWithFormat:@"%@ %@", first, last] : last)
		: first;
	if (!name.length)
		name = TGMembersString(user, @"username");
	return name.length ? name : TGStr_Contacts_UnknownName();
}

- (NSArray *)userRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.users enumerateObjectsUsingBlock:^(NSDictionary *user, NSUInteger index, BOOL *stop) {
		if (![user isKindOfClass:NSDictionary.class])
			return;
		int64_t userId = TGMembersUserId(user);
		NSString *username = TGMembersString(user, @"username");
		NSString *subtitle = username.length ? [NSString stringWithFormat:@"@%@", username] : nil;
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"user.%lu", (unsigned long)index]
														  title:[self nameOfUser:user]
													   subtitle:subtitle
														 action:nil];
		if (userId != 0) {
			NSNumber *key = [NSNumber numberWithLongLong:userId];
			row = [[row tappedWith:^{ [weakSelf toggleUser:user]; }] checkedWhen:[self.picked containsObject:key]];
		}
		[rows addObject:row];
	}];
	return rows;
}

- (void)toggleUser:(NSDictionary *)user {
	int64_t userId = TGMembersUserId(user);
	if (userId == 0)
		return;
	NSNumber *key = [NSNumber numberWithLongLong:userId];
	if ([self.picked containsObject:key]) {
		[self.picked removeObject:key];
		[self.pickedNames removeObjectForKey:key];
	} else {
		[self.picked addObject:key];
		[self.pickedNames setObject:[self nameOfUser:user] forKey:key];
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
	[[TGClient shared] addMembers:ids toGroup:_chatId completion:^(NSArray *failedUserIds, NSString *errorMessage) {
		TGGroupAddMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.adding = NO;

		if (errorMessage.length) {
			[strongSelf refreshScreen];
			[[[TGAlertView alloc] initWithTitle:nil message:errorMessage cancelButtonTitle:TGStr_Common_OK()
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

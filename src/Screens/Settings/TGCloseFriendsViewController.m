#import "TDUser.h"
#import "TDError.h"
#import "TGCloseFriendsViewController.h"
#import "TGCloseFriendsScreen.h"
#import "TGTableRow.h"
#import "TGFormSaveState.h"
#import "TGCloseFriendsStatus.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGContactsService.h"
#import "TGClient+Contacts.h"
#import "TGSnackbar.h"

@interface TGCloseFriendsViewController () <TGCloseFriendsScreenSource>

@property (nonatomic, strong) NSArray *contacts;
@property (nonatomic, strong) NSMutableSet *chosen;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

@implementation TGCloseFriendsViewController

- (instancetype)init {
	self = [super init];
	if (self == nil)
		return nil;
	_contacts = @[];
	_chosen = [NSMutableSet set];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGCloseFriendsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil || ![users isKindOfClass:NSArray.class]) {
			strongSelf.loadFailed = YES;
			strongSelf.loaded = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.contacts = users;
		[TGContactsService contactCloseFriendsWithCompletion:^(NSArray *close, TDError *error) {
			TGCloseFriendsViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (error != nil || ![close isKindOfClass:NSArray.class]) {
				innerSelf.loadFailed = YES;
			} else {
				[innerSelf.chosen removeAllObjects];
				for (TDUser *user in close) {
					[innerSelf.chosen addObject:@(user.identifier)];
				}
			}
			innerSelf.loaded = YES;
			[innerSelf refreshScreen];
		}];
	}];
}

- (NSString *)nameOfUser:(TDUser *)user {
	NSString *first = user.firstName ?: @"";
	NSString *last = user.lastName ?: @"";
	NSString *name = [[NSString stringWithFormat:@"%@ %@", first, last]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	return name.length ? name : TGStr_User_DeletedAccount();
}

- (BOOL)canSave {
	return TGFormCanSave(self.loaded, self.loadFailed, NO);
}

- (NSString *)captionText {
	return TGCloseFriendsFooterText(self.loaded, self.loadFailed, self.chosen.count);
}

- (NSArray *)friendRows {
	if (!self.loaded || self.loadFailed)
		return @[];
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.contacts enumerateObjectsUsingBlock:^(TDUser *user, NSUInteger index, BOOL *stop) {
		NSNumber *userId = @(user.identifier);
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"contact.%lu", (unsigned long)index]
													   title:[self nameOfUser:user]
													  detail:nil
													copyable:NO];
		row = [[row tappedWith:^{ [weakSelf toggleFriend:userId]; }] checkedWhen:[self.chosen containsObject:userId]];
		[rows addObject:row];
	}];
	return rows;
}

- (void)toggleFriend:(NSNumber *)userId {
	if ([self.chosen containsObject:userId])
		[self.chosen removeObject:userId];
	else
		[self.chosen addObject:userId];
	[self refreshScreen];
}

- (void)commit {
	NSArray *ids = [self.chosen allObjects];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setCloseFriends:ids completion:^(TDError *error) {
		TGCloseFriendsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							   text:TGStr_Toast_CouldNotSaveCloseFriends()
							seconds:2
						   onCommit:nil];
			return;
		}
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

@end

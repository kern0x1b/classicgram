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
	__block __weak TGCloseFriendsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGCloseFriendsScreenBuild(source); } style:TGCloseFriendsScreenStyle()];
	if (self == nil)
		return nil;
	source = self;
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
		strongSelf.contacts = [users isKindOfClass:NSArray.class] ? users : @[];
		[TGContactsService contactCloseFriendsWithCompletion:^(NSArray *close, TDError *error) {
			TGCloseFriendsViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			innerSelf.loadFailed = error != nil;
			if (error == nil) {
				[innerSelf.chosen removeAllObjects];
				for (NSDictionary *user in ([close isKindOfClass:NSArray.class] ? close : @[])) {
					NSNumber *userId = [user[@"id"] isKindOfClass:NSNumber.class] ? user[@"id"] : nil;
					if (userId)
						[innerSelf.chosen addObject:userId];
				}
			}
			innerSelf.loaded = YES;
			[innerSelf refreshScreen];
		}];
	}];
}

- (NSString *)nameOfUser:(NSDictionary *)user {
	NSString *first = [user[@"first_name"] isKindOfClass:NSString.class] ? user[@"first_name"] : @"";
	NSString *last = [user[@"last_name"] isKindOfClass:NSString.class] ? user[@"last_name"] : @"";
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
	[self.contacts enumerateObjectsUsingBlock:^(NSDictionary *user, NSUInteger index, BOOL *stop) {
		NSNumber *userId = [user[@"id"] isKindOfClass:NSNumber.class] ? user[@"id"] : nil;
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"contact.%lu", (unsigned long)index]
													   title:[self nameOfUser:user]
													  detail:nil
													copyable:NO];
		if (userId) {
			row = [[row tappedWith:^{ [weakSelf toggleFriend:userId]; }] checkedWhen:[self.chosen containsObject:userId]];
		}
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

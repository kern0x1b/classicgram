#import "TDUser.h"
#import "TGContactsViewController.h"
#import "TGStringTruncation.h"
#import "TGContactsViewControllerInternal.h"
#import "TGContactsModels.h"
#import "TGContactRowData.h"
#import "TGFlatActionCell.h"
#import "TGContactRowCell.h"
#import "TGInviteFriendsViewController.h"
#import "TGSecretChatViewController.h"
#import "TGContactsService.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGImageDecode.h"
#import "TGNewContactViewController.h"
#import "RootViewController.h"
#import "UIView+SafeTint.h"
#import "TGEmoji.h"
#import <QuartzCore/QuartzCore.h>
#import <AddressBook/AddressBook.h>
#import <dlfcn.h>
#import "TGAlertView.h"
#import "TGImageRender.h"

const NSUInteger kContactPhotoCacheCount = 80;
const NSUInteger kContactPhotoCacheBytes = 2 * 1024 * 1024;
const NSUInteger kContactInitialsCacheCount = 256;

NSUInteger TGContactPhotoCost(UIImage *image) {
	CGImageRef bitmap = image.CGImage;
	if (!bitmap)
		return (NSUInteger)(image.size.width * image.size.height * 4);
	return (NSUInteger)(CGImageGetWidth(bitmap) * CGImageGetHeight(bitmap) * 4);
}

NSString *const TGContactActionInvite = @"invite";
NSString *const TGContactActionNewGroup = @"newGroup";
NSString *const TGContactActionNewChannel = @"newChannel";
NSString *const TGContactActionLink = @"link";

BOOL TGContactsTabletLayout(void) {
	return [RootViewController isSplitLayoutActive];
}

BOOL TGContactsShowInDetailPane(UIViewController *sender,
	UIViewController *target) {
	(void)sender;
	if (!target || !TGContactsTabletLayout())
		return NO;
	return [RootViewController pushInDetail:target];
}

CGFloat TGContactsScreenWidth(void) {
	return [UIScreen mainScreen].bounds.size.width;
}

UIImage *TGContactsScaledImage(NSString *name, CGFloat side) {
	static NSMutableDictionary *cache = nil;
	if (!cache)
		cache = [NSMutableDictionary dictionary];
	NSString *key = [NSString stringWithFormat:@"%@-%d", name, (int)side];
	UIImage *cached = cache[key];
	if (cached)
		return cached;
	UIImage *source = [UIImage imageNamed:name];
	if (!source)
		return nil;
	UIImage *scaled = TGRenderImage(CGSizeMake(side, side), NO, 0.0f, ^{
		[source drawInRect:CGRectMake(0, 0, side, side)];
	});
	if (scaled)
		cache[key] = scaled;
	return scaled;
}

NSString *TGContactsSortedByPresenceTitle(void) {
	return TGStr_Contacts_SortedByLastSeenTime();
}

@implementation TGContactsViewController

- (instancetype)init {
	TGContactsListBridge *list = [[TGContactsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	self.users = @[];
	self.photos = [[NSCache alloc] init];
	self.photos.countLimit = kContactPhotoCacheCount;
	self.photos.totalCostLimit = kContactPhotoCacheBytes;
	self.initialsAvatars = [[NSCache alloc] init];
	self.initialsAvatars.countLimit = kContactInitialsCacheCount;
	self.photosRequested = [NSMutableSet set];
	self.photosFailed = [NSMutableSet set];
	self.photosLoading = [NSMutableSet set];
	self.closeFriendIds = [NSMutableSet set];
	self.badges = [NSMutableDictionary dictionary];
	self.badgesRequested = [NSMutableSet set];
	self.emojiStatusIcons = [NSMutableDictionary dictionary];
	self.emojiStatusIconsRequested = [NSMutableSet set];
	self.emojiStatusImages = [[NSCache alloc] init];
	self.emojiStatusImagesRequested = [NSMutableSet set];
	self.birthdays = [NSMutableDictionary dictionary];
	self.contactUsers = [NSMutableDictionary dictionary];
	[self updateContactSortOrder];
	[self loadContactSortMode];
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGContactsModels *container, NSError *error))completion {
	TGContactsModels *container = [[TGContactsModels alloc] init];
	container.models = [self contactModels];
	completion(container, nil);
}

- (void)selectModel:(TGContactRowData *)model {
	[self openContactUser:model.user];
}

- (void)longPressModel:(TGContactRowData *)model {
	if (!self.pickerMode)
		[self showActionsForUser:model.user];
}

- (void)removeModel:(TGContactRowData *)model {
	if (!self.pickerMode)
		[self deleteContact:model.user];
}

- (void)displayModel:(TGContactRowData *)model {
	[self loadBadgesForUser:model.user];
	[self requestPhotoForUser:model.user];
}

- (void)endDisplayModel:(TGContactRowData *)model {
	[self releasePhotoForUser:model.user];
}

- (BOOL)hasBanner {
	return [self phonebookBannerVisible];
}

- (NSString *)bannerTitle {
	return TGStr_Contacts_AccessDeniedError();
}

- (void)bannerPressed {
	[self phonebookDeniedBannerPressed];
}

- (BOOL)showsActions {
	return !self.pickerMode && !self.filteredUsers;
}

- (BOOL)showsLink {
	return [self shareableLink].length > 0;
}

- (BOOL)hasLeadingSections {
	return [self hasBanner] || [self showsActions];
}

- (NSArray *)indexTitles {
	return [self indexTitlesForScreen];
}

- (BOOL)showsSort {
	return [self showsSortBarItem];
}

- (void)sortTapped {
	[self presentSortSheet];
}

- (void)searchChanged:(NSString *)text {
	[self applySearchText:text];
}

- (void)reloadContacts {
	[self reloadContactList];
}

+ (UIViewController *)secretChatInfoForChat:(int64_t)chatId
									 userId:(int64_t)userId
									   name:(NSString *)name {
	TGSecretChatViewController *info = [[TGSecretChatViewController alloc] init];
	info.chatId = chatId;
	info.secretChatId = [TGContactsService secretChatIdForChat:chatId];
	info.userId = userId;
	info.peerName = name;
	return info;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.userStatusChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.userStatusChangedObserverToken];
	if (self.addressBookOrderMayHaveChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.addressBookOrderMayHaveChangedObserverToken];
	if (self.contactsDidChangeObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.contactsDidChangeObserverToken];
	[self stopObservingAddressBookExternalChanges];
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
}

NSString *TGContactSortKey(TDUser *u, BOOL byFirstName) {
	NSString *primary = byFirstName ? u.firstName : u.lastName;
	if (primary.length)
		return primary;
	NSString *secondary = byFirstName ? u.lastName : u.firstName;
	if (secondary.length)
		return secondary;
	return TGContactName(u);
}

NSString *TGContactSectionLetter(TDUser *u, BOOL byFirstName) {
	NSString *key = TGContactSortKey(u, byFirstName);
	if (!key.length)
		return @"#";
	NSString *letter = [TGSafeFirstCharacter(key) uppercaseString];
	unichar c = [letter characterAtIndex:0];
	if ((c >= '0' && c <= '9') || [[NSCharacterSet symbolCharacterSet] characterIsMember:c] || ![[NSCharacterSet alphanumericCharacterSet] characterIsMember:c])
		return @"#";
	return letter;
}

- (void)updateContactSortOrder {
	self.sortByFirstName = (ABPersonGetSortOrdering() != kABPersonSortByLastName);
	self.displayFirstNameFirst =
		(ABPersonGetCompositeNameFormat() != kABPersonCompositeNameFormatLastNameFirst);
}

- (void)addressBookOrderMayHaveChanged {
	BOOL sortByFirst = self.sortByFirstName;
	BOOL displayFirst = self.displayFirstNameFirst;
	[self updateContactSortOrder];
	if (sortByFirst == self.sortByFirstName && displayFirst == self.displayFirstNameFirst)
		return;
	[self refreshTable];
}

- (void)sortUsers {
	BOOL byFirstName = self.sortByFirstName;
	if (self.sortByLastSeen && !self.pickerMode) {
		NSMutableDictionary *ranks = [NSMutableDictionary dictionaryWithCapacity:self.users.count];
		for (TDUser *u in self.users)
			ranks[@(u.identifier)] = @([TGUserPresence presenceForStatus:u.status].rank);
		self.users = [self.users sortedArrayUsingComparator:^NSComparisonResult(TDUser *a, TDUser *b) {
			long long rankA = [ranks[@(a.identifier)] longLongValue];
			long long rankB = [ranks[@(b.identifier)] longLongValue];
			if (rankA != rankB)
				return rankA > rankB ? NSOrderedAscending : NSOrderedDescending;
			return [TGContactSortKey(a, byFirstName)
				localizedCaseInsensitiveCompare:TGContactSortKey(b, byFirstName)];
		}];
		return;
	}
	self.users = [self.users sortedArrayUsingComparator:^NSComparisonResult(TDUser *a, TDUser *b) {
		NSString *letterA = TGContactSectionLetter(a, byFirstName);
		NSString *letterB = TGContactSectionLetter(b, byFirstName);
		BOOL hashA = [letterA isEqualToString:@"#"];
		BOOL hashB = [letterB isEqualToString:@"#"];
		if (hashA != hashB)
			return hashA ? NSOrderedDescending : NSOrderedAscending;
		if (!hashA) {
			NSComparisonResult byLetter = [letterA compare:letterB];
			if (byLetter != NSOrderedSame)
				return byLetter;
		}
		NSComparisonResult result = [TGContactSortKey(a, byFirstName)
			localizedCaseInsensitiveCompare:TGContactSortKey(b, byFirstName)];
		if (result != NSOrderedSame)
			return result;
		NSString *otherA = byFirstName ? a.lastName : a.firstName;
		NSString *otherB = byFirstName ? b.lastName : b.firstName;
		if (!otherA.length || !otherB.length)
			return NSOrderedSame;
		return [otherA localizedCaseInsensitiveCompare:otherB];
	}];
}

- (BOOL)isCloseFriend:(TDUser *)u {
	return [self.closeFriendIds containsObject:@(u.identifier)];
}

- (void)reloadCloseFriends {
	__weak typeof(self) weakSelf = self;
	[TGContactsService contactCloseFriendsWithCompletion:^(NSArray *users, TDError *error) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf || error != nil)
			return;
		NSMutableSet *ids = [NSMutableSet set];
		if ([users isKindOfClass:NSArray.class]) {
			for (TDUser *u in users)
				[ids addObject:@(u.identifier)];
		}
		strongSelf.closeFriendIds = ids;
		[strongSelf reloadTableSoon];
	}];
}

@end

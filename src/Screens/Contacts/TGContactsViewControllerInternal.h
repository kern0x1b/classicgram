#import <UIKit/UIKit.h>
#import <AddressBook/AddressBook.h>
#import "TGContactsViewController.h"
#import "TGContactsScreen.h"
#import "TGContactName.h"
#import "TGContactRowMetrics.h"
#import "TGUserStatusDerivation.h"
#import "TDUser.h"
#import "TDBirthdate.h"

@class TDSticker;
@class TGContactsProgressWindow;
@class TGContactRowData;
@class TGTableRow;

extern const NSUInteger kContactPhotoCacheCount;
extern const NSUInteger kContactPhotoCacheBytes;
extern const NSUInteger kContactInitialsCacheCount;

NSString *TGContactsSortedByPresenceTitle(void);
extern NSString *const TGContactActionInvite;
extern NSString *const TGContactActionNewGroup;
extern NSString *const TGContactActionNewChannel;
extern NSString *const TGContactActionLink;

NSUInteger TGContactPhotoCost(UIImage *image);
BOOL TGContactsTabletLayout(void);
BOOL TGContactsShowInDetailPane(UIViewController *sender, UIViewController *target);
CGFloat TGContactsScreenWidth(void);
UIImage *TGContactsScaledImage(NSString *name, CGFloat side);
NSString *TGContactSortKey(TDUser *u, BOOL byFirstName);
NSString *TGContactSectionLetter(TDUser *u, BOOL byFirstName);

@interface TGContactsViewController () <TGContactsScreenSource, UIActionSheetDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) NSArray *users;
@property (nonatomic, strong) NSArray *filteredUsers;
@property (nonatomic, strong) NSArray *contactGroups;
@property (nonatomic, strong) NSArray *contactGroupTitles;
@property (nonatomic, strong) NSCache *photos;
@property (nonatomic, strong) NSCache *initialsAvatars;
@property (nonatomic, strong) NSMutableSet *photosRequested;
@property (nonatomic, strong) NSMutableSet *photosFailed;
@property (nonatomic, strong) NSMutableSet *photosLoading;
@property (nonatomic, strong) NSString *searchQuery;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, strong) UIView *phonebookAccessOverlay;
@property (nonatomic, assign) BOOL phonebookBannerShown;
@property (nonatomic, strong) NSMutableSet *closeFriendIds;
@property (nonatomic, strong) NSMutableDictionary *badges;
@property (nonatomic, strong) NSMutableSet *badgesRequested;
@property (nonatomic, strong) NSMutableDictionary *emojiStatusIcons;
@property (nonatomic, strong) NSMutableSet *emojiStatusIconsRequested;
@property (nonatomic, strong) NSCache *emojiStatusImages;
@property (nonatomic, strong) NSMutableSet *emojiStatusImagesRequested;
@property (nonatomic, assign) NSInteger importedCount;
@property (nonatomic, assign) BOOL importedCountKnown;
@property (nonatomic, strong) TDUser *actionUser;
@property (nonatomic, strong) NSString *actionBirthdate;
@property (nonatomic, assign) BOOL actionSheetShown;
@property (nonatomic, strong) NSMutableDictionary *birthdays;
@property (nonatomic, strong) TGContactsProgressWindow *progress;
@property (nonatomic, assign) BOOL importing;
@property (nonatomic, copy) NSString *contactLink;
@property (nonatomic, assign) NSInteger contactLinkExpiresIn;
@property (nonatomic, strong) NSDate *contactLinkFetchedAt;
@property (nonatomic, assign) BOOL contactLinkRequested;
@property (nonatomic, assign) BOOL buildingInviteList;
@property (nonatomic, strong) NSMutableDictionary *contactUsers;
@property (nonatomic, strong) TDUser *actionUserDetails;
@property (nonatomic, assign) BOOL actionBirthdateReady;
@property (nonatomic, assign) BOOL actionUserDetailsReady;
@property (nonatomic, strong) NSArray *actionKeys;
@property (nonatomic, strong) NSArray *serverUsers;
@property (nonatomic, copy) NSString *serverQuery;
@property (nonatomic, strong) UIDatePicker *birthdayPicker;
@property (nonatomic, strong) UIActionSheet *birthdaySheet;
@property (nonatomic, strong) TDUser *birthdayUser;
@property (nonatomic, strong) TDUser *phoneShareUser;
@property (nonatomic, strong) TDUser *pendingDeleteUser;
@property (nonatomic, assign) BOOL creatingChannel;
@property (nonatomic, copy) NSString *myUsernameLink;
@property (nonatomic, assign) BOOL sortByFirstName;
@property (nonatomic, assign) BOOL displayFirstNameFirst;
@property (nonatomic, assign) BOOL sortByLastSeen;
@property (nonatomic, strong) UIBarButtonItem *addBarItem;
@property (nonatomic, strong) UIView *emptyPlaceholder;
@property (nonatomic, strong) UILabel *emptyTitleLabel;
@property (nonatomic, strong) UILabel *emptyHelpLabel;
@property (nonatomic, strong) id userStatusChangedObserverToken;
@property (nonatomic, strong) id addressBookOrderMayHaveChangedObserverToken;
@property (nonatomic, strong) id contactsDidChangeObserverToken;
@property (nonatomic, assign) ABAddressBookRef addressBookRef;
- (void)updateContactSortOrder;
- (void)sortUsers;
- (BOOL)isCloseFriend:(TDUser *)u;
- (void)reloadCloseFriends;
- (void)addressBookOrderMayHaveChanged;
@end

@interface TGContactsViewController (Sections)

- (NSArray *)sectionsForScreen;
- (NSArray *)indexTitlesForScreen;
- (void)rebuildContactGroups;
- (NSArray *)actionRowIdentifiers;
- (TGTableRow *)phonebookBannerRow;

@end

@interface TGContactsViewController (Rows)

- (NSArray *)contactRowsForUsers:(NSArray *)users;
- (TGContactRowData *)contactRowDataForUser:(TDUser *)u;
- (UIImage *)initialsAvatarForUser:(TDUser *)u;
- (TGTableRow *)actionRowForIdentifier:(NSString *)identifier;
- (void)runActionForIdentifier:(NSString *)identifier;
- (void)openContactUser:(TDUser *)u;

@end

@interface TGContactsViewController (Badges)

- (NSNumber *)fileIdForEmojiStatusSticker:(TDSticker *)sticker;
- (TGPeerBadges *)cachedBadgesForUserId:(NSNumber *)userId;
- (TDSticker *)cachedEmojiStatusStickerForUserId:(NSNumber *)userId;
- (UIImage *)cachedEmojiStatusImageForSticker:(TDSticker *)sticker;
- (void)loadBadgesForUser:(TDUser *)u;
- (void)loadEmojiStatusForUser:(TDUser *)u;
- (void)loadEmojiStatusImageForSticker:(TDSticker *)sticker;

@end

@interface TGContactsViewController (TableView)

- (TDUser *)userAtIndexPath:(NSIndexPath *)indexPath;

@end

#import "TGNotificationCatalog.h"

@interface TGContactsViewController (Refresh)

- (void)refreshTable;
- (void)reloadTableSoon;
- (void)userStatusChanged:(TGUserStatusDidChangePayload *)payload;

@end

@interface TGContactsViewController (Filtering)

- (void)applyFilter;
- (void)applySearchText:(NSString *)text;

@end

@interface TGContactsViewController (Layout)

- (void)buildOverscrollView;
- (void)buildTableBackground;
- (void)updateEmptyState;
- (void)layoutPhonebookAccessOverlay;
- (UIView *)buildPhonebookAccessOverlayAskingForAccess:(BOOL)askingForAccess;

@end

@interface TGContactsViewController (PhonebookAccess)

- (BOOL)phonebookAccessDenied;
- (BOOL)phonebookAccessUndetermined;
- (BOOL)phonebookBannerVisible;
- (void)updatePhonebookAccess;
- (void)phonebookDeniedBannerPressed;
- (void)resyncAddressBookAfterExternalChange;
- (void)startObservingAddressBookExternalChanges;
- (void)stopObservingAddressBookExternalChanges;

@end

@interface TGContactsViewController (Lifecycle)

- (void)reloadContactList;
- (void)loadInitialContactData;

@end

@interface TGContactsViewController (Chrome)

- (BOOL)showsSortBarItem;
- (void)applyAddBarItem;
- (void)buildAddBarItem;
- (void)presentSortSheet;
- (void)loadContactSortMode;
- (void)handleSortSheetAtIndex:(NSInteger)index;
- (void)newGroupTapped;
- (void)addContactTapped;

@end

@interface TGContactsViewController (ContactLink)

- (NSString *)shareableLink;
- (void)reloadMyUsernames;
- (void)reloadContactLink;
- (void)contactLinkTapped;
- (void)presentSheet:(UIActionSheet *)sheet;
- (void)handleLinkSheetAtIndex:(NSInteger)index;

@end

@interface TGContactsViewController (Birthdays)

- (NSString *)birthdayTextFrom:(TDBirthdate *)birthdate;
- (void)showBirthdayPickerForUser:(TDUser *)u;

@end

@interface TGContactsViewController (Actions)

- (void)showActionsForUser:(TDUser *)u;
- (void)deleteContact:(TDUser *)u;
- (void)newChannelTapped;
- (void)openTarget:(UIViewController *)target;

@end

@interface TGContactsViewController (Photos)

- (void)requestPhotoForUser:(TDUser *)u;
- (void)releasePhotoForUser:(TDUser *)u;
- (void)fetchMissingPhotos;

@end

@interface TGContactsViewController (Import)

- (void)reloadImportedCount;
- (void)startAddressBookImport;
- (void)inviteFriendsTapped;

@end

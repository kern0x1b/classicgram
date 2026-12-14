#import <UIKit/UIKit.h>
#import "TGChatListViewController.h"
#import "TGChatCell.h"
#import "TGChatListId.h"
#import "TGEmptyStateView.h"
#import "TGNotificationCatalog.h"

@class TDUpdate;
@class TGChatListListBridge;
@protocol TGChatListListHandler;
@class TGAvatarArrivalCoalescer;
@class TDSession;
@class TDChat;
@class TGUnreadMessageCountDidChangePayload;
@class TGUnreadChatCountDidChangePayload;

extern const NSTimeInterval kChatListDeferredActionDelay;

NSString *TGAvatarKeyForChat(TDChat *chat);
UIColor *TGSecretChatColour(void);
NSString *TGChatDateParts(NSTimeInterval unix, NSString **suffix, BOOL *bold);

@interface TGChatListViewController () <UISearchBarDelegate, UIAlertViewDelegate, UIActionSheetDelegate>
@property (nonatomic, strong) TGChatListListBridge *list;
@property (nonatomic, assign) CGRect sheetAnchorRect;
@property (nonatomic, strong) NSArray<TDChat *> *chats;
@property (nonatomic, assign) BOOL showsArchive;
@property (nonatomic, assign) NSInteger folderId;
@property (nonatomic, strong) NSMutableDictionary *avatars;
@property (nonatomic, strong) NSMutableSet *avatarsRequested;
@property (nonatomic, strong) NSMutableSet *avatarsInFlight;
@property (nonatomic, strong) NSMutableSet *avatarsFailedOnce;
@property (nonatomic, strong) TGAvatarArrivalCoalescer *avatarArrivals;
@property (nonatomic, assign) NSTimeInterval lastAvatarSweep;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) NSArray *searchResults;
@property (nonatomic, strong) TDChat *actionChat;
@property (nonatomic, strong) NSMutableSet<NSNumber *> *chatsPendingDeletion;
@property (nonatomic, strong) TDChat *chatPendingDeleteChoice;
@property (nonatomic, assign) CGFloat headerHeight;
@property (nonatomic, assign) CGFloat headerBuiltWidth;
@property (nonatomic, copy) NSString *headerSignature;
@property (nonatomic, assign) CGFloat scrollAnchor;
@property (nonatomic, assign) BOOL searchBarRevealed;
@property (nonatomic, assign) BOOL archiveAvailable;
@property (nonatomic, assign) BOOL archiveRevealed;
@property (nonatomic, assign) CGFloat archiveRowTop;
@property (nonatomic, weak) TGChatCell *archiveRowView;
@property (nonatomic, assign) BOOL initialScrollApplied;
@property (nonatomic, strong) NSMutableDictionary *avatarMinis;
@property (nonatomic, assign) BOOL warmedFirstFrameAvatars;
@property (nonatomic, strong) TGEmptyStateView *emptyContainer;
@property (nonatomic, copy) NSString *loadErrorText;

- (BOOL)hasLoadError;
- (void)retryLoadMore;
- (void)buildRowCaches;
- (void)applySeparatorStyle;
@property (nonatomic, strong) UIView *overscrollFiller;
@property (nonatomic, strong) id themeObserver;
@property (nonatomic, strong) id storyObserver;
@property (nonatomic, strong) id birthdayObserver;
@property (nonatomic, strong) id chatsChangedObserver;
@property (nonatomic, strong) id unreadBadgesObserver;
@property (nonatomic, strong) id unreadReactionsObserver;
@property (nonatomic, strong) id connectionStateObserver;
@property (nonatomic, strong) id accountSwitchObserver;
@property (nonatomic, strong) NSArray *sheetItems;
@property (nonatomic, strong) NSDictionary *archiveSettings;
@property (nonatomic, assign) CGPoint menuPoint;
@property (nonatomic, strong) NSMutableDictionary *listUnread;
@property (nonatomic, strong) NSMutableSet *listUnreadIsNative;
@property (nonatomic, assign) NSInteger folderLimit;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) NSInteger firstScreenRowLimit;
@property (nonatomic, assign) BOOL refreshAfterFrameScheduled;
@property (nonatomic, strong) NSArray *storyPosters;
@property (nonatomic, strong) NSMutableDictionary *storyPostersById;
@property (nonatomic, assign) NSInteger storyProbesPending;
@property (nonatomic, assign) NSTimeInterval lastStorySweep;
@property (nonatomic, strong) UILabel *titleLabelView;
@property (nonatomic, strong) UIView *titleStatusContainer;
@property (nonatomic, strong) UILabel *titleStatusLabel;
@property (nonatomic, strong) UIActivityIndicatorView *titleStatusIndicator;
@property (nonatomic, copy) NSString *connectionText;
@property (nonatomic, weak) TGChatCell *openSwipeCell;
@property (nonatomic, strong) NSMutableDictionary *secretStatuses;
@property (nonatomic, strong) NSMutableSet *secretStatusesRequested;
@property (nonatomic, strong) NSMutableSet *secretStatusesFailed;
@property (nonatomic, strong) TDSession *unconfirmedSession;
@property (nonatomic, strong) NSArray *folderSheetItems;
@property (nonatomic, strong) NSArray *rowActionKinds;
@property (nonatomic, assign) int64_t chatPendingCustomMute;
@property (nonatomic, strong) UIView *mutePickerPanel;
@property (nonatomic, strong) UIDatePicker *mutePicker;
@property (nonatomic, strong) NSArray *folderNewChats;
@property (nonatomic, assign) NSInteger folderNewChatsFolderId;
@property (nonatomic, strong) NSArray *listsToAddIds;
@property (nonatomic, assign) BOOL actionChatUnread;
@property (nonatomic, strong) id folderObserver;
@property (nonatomic, strong) id folderLayoutObserver;
@property (nonatomic, strong) id unreadMessageCountObserver;
@property (nonatomic, strong) id unreadChatCountObserver;
@property (nonatomic, strong) id unconfirmedSessionObserver;
@property (nonatomic, strong) id secretChatStateObserver;
@property (nonatomic, strong) NSMutableSet *foldersPumped;
@property (nonatomic, assign) BOOL multiSelecting;
@property (nonatomic, strong) NSMutableSet *selectedChatIds;
@property (nonatomic, strong) UIView *batchPanel;
@property (nonatomic, strong) UIBarButtonItem *rightItemBeforeMultiSelect;
@property (nonatomic, strong) UIBarButtonItem *leftItemBeforeMultiSelect;
@property (nonatomic, assign) BOOL interactiveMoveInProgress;
@property (nonatomic, assign) BOOL reloadPendingAfterInteractiveMove;
@end

@interface TGChatListViewController (Internal)

- (void)installUnreadMessageCountObserver;
- (void)installSecretChatStateObserver;

- (void)reload;
- (NSArray *)headerRows;
- (NSArray *)visibleChats;
- (void)setChat:(int64_t)chatId read:(BOOL)read;
- (void)setChat:(int64_t)chatId muteForSeconds:(NSInteger)seconds;
- (void)setChat:(int64_t)chatId archived:(BOOL)archived;

@end

@interface TGChatListViewController (MultiSelect)

- (void)beginMultiSelectWithChat:(int64_t)chatId;
- (void)endMultiSelect;
- (void)toggleMultiSelectForChat:(TDChat *)chat;
- (void)updateMultiSelectChrome;
- (void)buildBatchPanel;

@end

@interface TGChatListViewController (FolderInviteLinks)

- (void)askFolderInviteLink;
- (void)checkFolderInviteLink:(NSString *)link;
- (UIView *)folderStripWithWidth:(CGFloat)width top:(CGFloat)top;
- (NSArray *)folderStripEntries;
- (NSString *)folderStripCaptions;
- (UIButton *)folderStripButtonForEntry:(NSDictionary *)entry
								   font:(UIFont *)font
								   left:(CGFloat)left
							normalPlate:(UIImage *)normalPlate
						  selectedPlate:(UIImage *)selectedPlate;
- (void)styleFolderStripLabel:(UILabel *)label selected:(BOOL)selected;
- (void)folderButtonHeld:(UILongPressGestureRecognizer *)hold;
- (void)folderButtonTapped:(UIButton *)button;
- (UIView *)storyTrayWithWidth:(CGFloat)width top:(CGFloat)top;
- (UIView *)storyTrayCellForPoster:(NSDictionary *)poster index:(NSUInteger)index left:(CGFloat)x;
- (void)storyCellTapped:(UITapGestureRecognizer *)tap;
- (void)refreshStoryPosters;
- (void)loadActiveStoriesForPosters;
- (void)commitStoryPosters;
- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar;
- (void)styleSearchBar;
- (BOOL)splitLayoutActive;
- (void)presentChatController:(UIViewController *)controller;
- (void)openSavedMessages;
- (void)composeTapped:(UIView *)source;
- (void)startNewMessage;
- (void)reload;
- (void)pumpFolderIfEmpty:(NSInteger)folderId;
- (void)refreshUnreadCounters;
- (void)handleUnreadMessageCountUpdate:(TGUnreadMessageCountDidChangePayload *)payload;
- (void)handleUnreadChatCountUpdate:(TGUnreadChatCountDidChangePayload *)payload;
- (NSString *)unreadSuffixForList:(TGChatListId)list;
- (void)loadMoreIfNeeded;
- (NSArray *)headerRows;
- (void)openArchive;
- (TGChatListId)currentListId;
- (void)presentSheet:(UIActionSheet *)sheet;
- (void)anchorSheetToView:(UIView *)view;
- (void)anchorSheetToRowAtIndexPath:(NSIndexPath *)path;
- (void)anchorSheetToRowWithIdentifier:(NSString *)identifier;
- (void)presentSheetForItemsWithTitle:(NSString *)title cancelTitle:(NSString *)cancelTitle;
- (void)foldersTapped:(UIView *)source;
- (void)listOptionsTapped;
- (void)actionsTapped;
- (void)addStory;
- (void)openFolderManagement;
- (void)markCurrentListAsRead;
- (void)archiveOptionsTapped;
- (void)showArchiveSettings;
- (void)actionSheet:(UIActionSheet *)sheet didDismissWithButtonIndex:(NSInteger)index;
- (void)showFolderFromSheetItem:(NSDictionary *)item;
- (void)toggleArchiveSettingWithKey:(NSString *)key;
- (void)dropAvatarForKey:(NSString *)avatarKey;
- (void)evictAvatarsOutsideRows:(NSInteger)margin;
- (void)didReceiveMemoryWarning;
- (NSSet *)avatarKeysWithinRows:(NSInteger)margin;
- (NSSet *)minithumbnailKeysWithinRows:(NSInteger)margin;
- (NSSet *)avatarKeysWanted;
- (BOOL)storyPostersUseAvatarKey:(NSString *)avatarKey;
- (TDChat *)chatShownByCell:(TGChatCell *)cell;
- (void)applyArrivedAvatarForKey:(NSString *)avatarKey;
- (void)reportFirstRows;
- (UIImage *)blurredAvatarPlaceholderForChat:(TDChat *)chat;
- (void)warmAvatarPlaceholders;
- (NSNumber *)avatarFileIdForKey:(NSString *)avatarKey;
- (void)startAvatarLoadForKey:(NSString *)avatarKey;
- (void)loadCachedAvatarsForFirstFrame;
- (void)applyPrefetchedAvatars:(NSSet *)avatarKeys;
- (void)downloadAvatarForKey:(NSString *)avatarKey;
- (void)avatarFailed:(NSString *)avatarKey;
- (void)fetchMissingAvatars;
- (void)fetchMissingAvatarsThrottled;
- (NSString *)secretHandshakeTextForChat:(TDChat *)chat;
- (void)secretChatStateNotificationReceived:(TGSecretChatStateDidChangePayload *)payload;

@end

@interface TGChatListViewController (Table)

- (void)rowHeld:(UILongPressGestureRecognizer *)hold;
- (void)showActionsForChatAtIndexPath:(NSIndexPath *)path;
- (void)presentActionsForChatAtIndexPath:(NSIndexPath *)path chat:(int64_t)expected markedUnread:(BOOL)markedUnread;
- (NSArray *)rowActionItemsForChat:(int64_t)chatId
							pinned:(BOOL)pinned
							 muted:(BOOL)muted
							unread:(BOOL)unread
						hasFolders:(BOOL)hasFolders
							 group:(BOOL)isGroup;
- (NSArray *)rowActionKindsWithFolders:(BOOL)hasFolders;
- (void)runChatAction:(NSInteger)choice;
- (void)showFoldersForChat:(int64_t)chatId;
- (void)showAllFoldersForChat:(int64_t)chatId;
- (void)toggleChat:(int64_t)chatId inFolder:(NSInteger)folderId;
- (void)setChat:(int64_t)chatId read:(BOOL)read;
- (BOOL)chatIsUnread:(TDChat *)chat;
- (void)showNotificationsAlertWithMessage:(NSString *)message;
- (NSArray *)notificationMenuKindsForChatMuted:(BOOL)muted usesDefault:(BOOL)usesDefault;
- (NSArray *)notificationMenuItemsForChat:(int64_t)chatId
									muted:(BOOL)muted
								  preview:(BOOL)preview
							  usesDefault:(BOOL)usesDefault;
- (void)togglePreviewForChat:(int64_t)chatId currentlyOn:(BOOL)preview;
- (void)applyNotificationMenuKind:(NSString *)kind
						  forChat:(int64_t)chatId
						previewOn:(BOOL)preview;
- (void)showNotificationOptionsForChat:(int64_t)chatId;
- (void)showMuteDurationsForChat:(int64_t)chatId;
- (void)askCustomMuteForChat:(int64_t)chatId;
- (void)dismissMutePicker;
- (void)commitMutePicker;
- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex;
- (NSString *)unmuteTitleForChat:(int64_t)chatId;
- (void)setChat:(int64_t)chatId archived:(BOOL)archived;
- (NSInteger)pinnedChatCount;
- (void)showChatPinLimitReachedAlert:(NSInteger)max;
- (void)pinChat:(int64_t)chatId pinned:(BOOL)pinned;
- (void)confirmDeleteChat:(TDChat *)chat;
- (void)runChatDeleteChoiceAtIndex:(NSInteger)index;
- (void)beginDeletingChat:(int64_t)chatId revoke:(BOOL)revoke;

@end

@interface TGChatListViewController (Search)

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar;
- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar;
- (NSArray *)visibleChats;
- (TDChat *)chatAtIndexPath:(NSIndexPath *)path;
- (NSArray *)chatsWithinRows:(NSInteger)margin;
- (NSArray *)swipeKindsForChat:(TDChat *)chat;
- (NSArray *)swipeActionsForKinds:(NSArray *)kinds chat:(TDChat *)chat;
- (void)closeOpenSwipeCellAnimated:(BOOL)animated;
- (void)runSwipeAction:(NSString *)kind forCell:(TGChatCell *)cell;
- (void)headerRowTapped:(NSString *)kind;
- (void)chatRowTapped:(TDChat *)chat;
- (void)reorderPinnedChatFrom:(NSInteger)from to:(NSInteger)to;
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell
	forRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell
	   forRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)prefetchOpenHistoryForChat:(int64_t)chatId;

@end

@interface TGChatListViewController (Observers)

- (void)installThemeObserver;
- (void)installFolderObserver;
- (void)installUnreadMessageCountObserver;
- (void)installUnreadChatCountObserver;
- (void)installUnconfirmedSessionObserver;
- (void)installSecretChatStateObserver;
- (void)installStoryObserver;
- (void)installClientHandlers;
- (void)installBirthdayObserver;

@end

@interface TGChatListViewController (NavigationBar)

- (void)installComposeButton;
- (void)updateEditingChrome;
- (BOOL)isPushedList;
- (NSString *)backTitle;
- (void)backTapped;
- (void)editTapped;
- (void)editHeld:(UILongPressGestureRecognizer *)hold;
- (void)endInteractiveMoveIfNeeded;
- (NSString *)defaultTitle;
- (UIView *)titleStatusView;
- (void)applyTitleView;

@end

@interface TGChatListViewController (Folders)

- (void)folderLayoutChanged;
- (void)foldersChanged;
- (BOOL)folderExists:(NSInteger)folderId;
- (NSArray *)folderList;
- (BOOL)hasFolders;
- (BOOL)usesFolderStrip;
- (BOOL)usesFolderChooser;
- (void)openFolder:(NSInteger)identifier;
- (void)refreshFolderNewChats;
- (void)addNewFolderChats;
- (void)dismissNewFolderChats;

@end

@interface TGChatListViewController (Stories)

- (void)handleStoryUpdate:(TGStoryUpdatePayload *)payload;
- (NSString *)storyTitleForChat:(int64_t)chatId;
- (NSNumber *)storyPhotoFileIdForChat:(int64_t)chatId;
- (void)mergeStoryPosterForChat:(int64_t)chatId attempt:(NSInteger)attempt;

@end

@interface TGChatListViewController (Archive)

- (BOOL)archiveBannerAllowed;
- (void)revealArchiveIfPulled:(UIScrollView *)scrollView;
- (void)collapseArchiveIfScrolledPast;
- (void)toggleArchiveHiddenByDefaultFromCell:(TGChatCell *)cell;
- (TGChatCell *)archiveHeaderRowWithWidth:(CGFloat)width top:(CGFloat)top count:(NSUInteger)__unused archivedCount;
- (void)archiveRowTapped;

@end

@interface TGChatListViewController (Scrolling)

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView;
- (BOOL)searchBarActive;
- (void)revealSearchBarIfPulled:(UIScrollView *)scrollView;
- (void)hideSearchBarIfScrolledPast:(UIScrollView *)scrollView;
- (CGFloat)restingSearchBarOffset;
- (void)snapSearchBar:(UIScrollView *)scrollView;
- (void)resetSearchBarRevealOnAppear;
- (void)scrollViewDidScroll:(UIScrollView *)scrollView;
- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate;
- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView;
- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView;

@end

@interface TGChatListViewController (TableHeader)

- (void)rebuildTableHeader;
- (void)pinHeaderIfSearchBarClipped;
- (void)applyInitialScrollOffset;

@end

@interface TGChatListViewController (Banners)

- (UIView *)loginBannerWithWidth:(CGFloat)width top:(CGFloat)top;
- (UIButton *)bannerButtonWithTitle:(NSString *)title
							  frame:(CGRect)frame
							 action:(SEL)action
						destructive:(BOOL)destructive;
- (UIView *)folderInviteBannerWithWidth:(CGFloat)width top:(CGFloat)top;
- (UIView *)birthdayBannerWithWidth:(CGFloat)width top:(CGFloat)top;

@end

@interface TGChatListViewController (SessionReview)

- (void)refreshUnconfirmedSession;
- (void)fetchUnconfirmedSession;
- (void)confirmNewLogin;
- (void)terminateNewLogin;

@end

@interface TGChatListViewController (Birthdays)

- (void)handleCloseBirthdaysUpdate;
- (NSArray *)todaysBirthdayUsers;
- (void)dismissBirthdayBanner;
- (void)openBirthdayChat;

@end

@interface TGChatListViewController (EmptyState)

- (void)buildOverscrollFiller;
- (void)buildEmptyContainer;
- (void)updateEmptyState;
- (NSDictionary *)emptyStateWording;
- (void)emptyActionButtonTapped;
- (void)layoutEmptyContent;

@end

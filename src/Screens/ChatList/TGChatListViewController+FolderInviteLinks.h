#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (FolderInviteLinks)
- (void)askFolderInviteLink;
- (UIButton *)folderStripButtonForEntry:(NSDictionary *)entry
								   font:(UIFont *)font
								   left:(CGFloat)left
							normalPlate:(UIImage *)normalPlate
						  selectedPlate:(UIImage *)selectedPlate;
- (void)styleFolderStripLabel:(UILabel *)label selected:(BOOL)selected;
- (void)folderButtonHeld:(UILongPressGestureRecognizer *)hold;
- (void)folderButtonTapped:(UIButton *)button;
- (UIView *)storyTrayCellForPoster:(NSDictionary *)poster index:(NSUInteger)index left:(CGFloat)x;
- (void)storyCellTapped:(UITapGestureRecognizer *)tap;
- (void)refreshStoryPosters;
- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar;
- (void)startNewMessage;
- (void)pumpFolderIfEmpty:(NSInteger)folderId;
- (void)refreshUnreadCounters;
- (NSString *)unreadSuffixForList:(TGChatListId)list;
- (void)presentSheetForItemsWithTitle:(NSString *)title cancelTitle:(NSString *)cancelTitle;
- (void)listOptionsTapped;
- (void)addStory;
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
- (BOOL)storyPostersUseAvatarKey:(NSString *)avatarKey;
- (void)applyArrivedAvatarForKey:(NSString *)avatarKey;
- (void)reportFirstRows;
- (void)warmAvatarPlaceholders;
- (void)loadCachedAvatarsForFirstFrame;
- (void)applyPrefetchedAvatars:(NSSet *)avatarKeys;
- (void)downloadAvatarForKey:(NSString *)avatarKey;
- (void)avatarFailed:(NSString *)avatarKey;

@end

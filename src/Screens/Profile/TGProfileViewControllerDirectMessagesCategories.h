#import <UIKit/UIKit.h>

@interface TGProfileViewController (DirectMessages)

- (void)openOrToggleDirectMessagesGroup;

- (void)pushDirectMessagesTopics;

- (void)setDirectMessagesGroupEnabled:(BOOL)enabled
							 starCount:(NSInteger)starCount
							completion:(void (^)(BOOL ok))completion;

@end

@interface TGProfileViewController (SettingsDialogs)

- (void)showUnrestrictBoostActions;

- (void)showChannelMainProfileTabActions;

- (void)promptForChatTitle;

- (void)showChatPhotoActions;

- (void)promptForChatDescription;

- (void)promptForStickerSet;

- (void)confirmUpgradeToSupergroup;

- (void)confirmConvertToBroadcast;

- (void)confirmForumModeChange;

- (void)showChatHistoryActions;

- (void)showSlowModeActions;

- (void)editNote;

@end

@interface TGProfileViewController (SettingsUpdates)

- (void)applyUnrestrictBoostPresetAtIndex:(NSInteger)index;

- (void)applyChannelMainProfileTabAtIndex:(NSInteger)index;

- (void)upgradeToSupergroup;

- (void)applyUpgradedChatId:(int64_t)newChatId;

- (void)convertToBroadcastGroup;

- (void)setStickerSetNamed:(NSString *)name;

- (void)saveChatDescription:(NSString *)description;

@end

@interface TGProfileViewController (Navigation)

- (void)pushUsernamesInto:(UINavigationController *)navigation;

- (void)pushGroupMembersInto:(UINavigationController *)navigation
				 adminsFirst:(BOOL)adminsFirst;

- (void)pushInviteLinksInto:(UINavigationController *)navigation;

- (void)pushGroupCallInto:(UINavigationController *)navigation;

- (void)pushChatEventsInto:(UINavigationController *)navigation;

- (void)pushStatisticsInto:(UINavigationController *)navigation;

- (void)pushBoostsInto:(UINavigationController *)navigation;

- (void)pushPermissionsInto:(UINavigationController *)navigation;

- (void)openStoriesList;

- (void)openSecretChatInfo;

- (void)openChatBackground;

- (void)openChatTheme;

- (void)startSecretChat;

- (void)openCommonGroups;

@end

@interface TGProfileViewController (PhotoEditing)

- (void)pickChatPhoto;

- (void)pickPersonalPhotoSuggesting:(BOOL)suggest;

- (void)removeChatPhoto;

- (void)removePersonalPhoto;

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;

- (NSString *)writeJpegOf:(UIImage *)image maxSide:(CGFloat)maxSide named:(NSString *)name;

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info;

- (void)applyPickedPersonalPhoto:(UIImage *)image suggest:(BOOL)suggest;

- (void)applyPickedStoryPhoto:(UIImage *)image;

- (void)applyPickedChatPhoto:(UIImage *)image;

@end

@interface TGProfileViewController (Reporting)

- (void)reportUser;

- (void)reportGroupWithOption:(NSData *)optionId text:(NSString *)text;
- (void)handleReportResult:(TDReportChatResult *)result error:(TDError *)error;

- (void)showReportOptionsSheet:(NSArray<TDReportOption *> *)options title:(NSString *)title;

- (void)promptForReportTextWithTitle:(NSString *)title optionId:(NSData *)optionId optional:(BOOL)optional;

@end

@interface TGProfileViewController (ProfileDetails)

- (void)loadDetails;

- (void)loadGroupDetailRows;

- (void)loadUserDetailRows;

- (void)appendPhoneRowTo:(NSMutableArray *)rows fromUser:(TDUser *)user;

- (void)applyFallbackNameFromUser;

- (void)appendUsernameRowTo:(NSMutableArray *)rows fromUser:(TDUser *)user;

- (void)loadFullUserProfile;

- (NSString *)businessHoursText;

- (void)rebuildDetailRows;

- (void)loadNoteAndCommonGroups;

- (void)loadMedia;

@end

@interface TGProfileViewController (Toast)

- (void)showToast:(NSString *)text;

@end

@interface TGProfileViewController (Lifecycle)

- (void)viewWillAppear:(BOOL)animated;

- (void)viewWillDisappear:(BOOL)animated;

@end


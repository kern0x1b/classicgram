#import <UIKit/UIKit.h>

@interface TGProfileViewController (ManagementLoading)

- (void)refreshDerivedManagementRights;
- (void)loadManagement;
- (void)loadChannelExtras;
- (void)loadManagementFlags;
- (void)loadBoostSummary;
- (void)loadChannelSignatures;
- (void)loadDiscussionGroupLink;
- (void)loadAdministrationSummary;

@end

@interface TGProfileViewController (ManagementRows)

- (void)rebuildManageRows;
- (void)appendVideoChatManageRowsTo:(NSMutableArray *)rows;
- (void)appendMembershipManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin;
- (void)appendChatEditingManageRowsTo:(NSMutableArray *)rows;
- (void)appendChannelManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin;
- (void)appendUsernamesManageRowTo:(NSMutableArray *)rows;
- (void)appendGroupManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin;
- (void)appendFlagManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin;
- (NSString *)forumRowValue;
- (NSString *)slowModeTitle:(NSInteger)seconds;

@end

@interface TGProfileViewController (ManagementForum)

- (void)loadViewAsTopics;
- (void)applyViewAsTopics:(BOOL)viewAsTopics;
- (void)loadForumTopicCount;
- (void)setForumMode:(BOOL)isForum;

@end

@interface TGProfileViewController (ManagementToggles)

- (void)toggleSignatures:(BOOL)authorsRow;
- (void)setHistoryAvailableTo:(BOOL)available;
- (void)toggleHiddenMembers;
- (void)toggleAntiSpam;
- (void)toggleProtectedContent;
- (void)toggleAutomaticTranslation;

@end

@interface TGProfileViewController (ManagementDiscussion)

- (void)openDiscussionGroup;
- (void)linkDiscussionChat:(int64_t)discussionChatId;
- (NSString *)discussionCandidateIneligibilitySuffix:(NSString *)tag;
- (NSString *)discussionCandidateIneligibilityToast:(NSString *)tag;

@end

@interface TGProfileViewController (ManagementSimilarChannels)

- (void)showSimilarChannels;
- (void)openSimilarChannelId:(int64_t)targetId title:(NSString *)title;

@end

@interface TGProfileViewController (ManagementInviteLinks)

- (void)showInviteLinkActions;
- (void)replacePrimaryInviteLink;
- (void)openLinkJoins;

@end

@interface TGProfileViewController (ManagementRowActions)

- (void)openChatId:(int64_t)chatId title:(NSString *)title;
- (void)openManageAction:(NSString *)action;
- (void)openManageRow:(NSInteger)row;

@end

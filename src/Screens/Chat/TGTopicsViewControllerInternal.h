#import "TGTopicsViewController.h"
#import "TGTopicsHelpers.h"
#import "TGLocalization.h"
#import "TGEmoji.h"
#import "TGChatViewController.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGActionSheet.h"
#import "TGTopicRowModel.h"
#import "TGPopupMenu.h"
#import "TGDateUtils.h"
#import "TGDateLabel.h"
#import "TGAlertView.h"
#import "TGEmptyStateView.h"
#import "TGTableRow.h"
#import "TGTopicCell.h"
#import "TGTopicRowData.h"
#import "TGTopicInfoViewController.h"
#import "TGTopicComposeViewController.h"

@class TDForumTopic;
@class TDForumTopics;

@interface TGTopicsViewController () <UIAlertViewDelegate>

@property (nonatomic, strong) NSArray *topics;
@property (nonatomic, assign) CGRect sheetAnchorRect;
@property (nonatomic, strong) NSArray *searchResults;
@property (nonatomic, copy) NSString *searchQuery;
@property (nonatomic, assign) BOOL searching;
@property (nonatomic, assign) BOOL canCreateTopics;
@property (nonatomic, assign) BOOL canManageTopics;
@property (nonatomic, assign) BOOL canPinMessages;
@property (nonatomic, assign) BOOL canDeleteTopics;
@property (nonatomic, assign) BOOL rightsLoaded;
@property (nonatomic, assign) NSInteger pendingColour;
@property (nonatomic, copy) NSString *pendingName;
@property (nonatomic, strong) TGEmptyStateView *emptyContainer;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) TDForumTopics *nextPage;
@property (nonatomic, assign) NSInteger totalCount;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) BOOL reachedEnd;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loadedOnce;
@property (nonatomic, strong) NSArray *iconChoices;
@property (nonatomic, strong) TDForumTopic *actionTopic;
@property (nonatomic, assign) BOOL deletingTopic;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, assign) CGPoint menuPoint;
@property (nonatomic, assign) BOOL reordering;
@property (nonatomic, assign) BOOL orderDirty;
@property (nonatomic, assign) BOOL reloadPendingAfterReorder;
@property (nonatomic, strong) NSArray *pinnedRowList;
@property (nonatomic, strong) NSArray *topicRowList;
@property (nonatomic, strong) id themeChangedObserverToken;
@property (nonatomic, strong) id customEmojiObserverToken;
@property (nonatomic, strong) id forumTopicObserverToken;

- (void)buildBackgroundView;
- (void)buildTitleView;
- (void)updateSubtitle;
- (void)updateEmptyState;
- (void)layoutEmptyContent;
- (void)themeChanged;
- (void)customEmojiChanged;

@end

@interface TGTopicsViewController (Loading)

- (void)loadFirstPage;
- (void)loadNextPage;
- (NSArray *)orderedTopics:(NSArray *)topics;

@end

@interface TGTopicsViewController (Search)

- (void)searchTextChanged:(NSString *)text;
- (void)runSearchNow;
- (void)clearSearch;

@end

@interface TGTopicsViewController (Rows)

- (void)rebuildTopicModels;
- (void)refreshModels;
- (UIImage *)avatarForTopic:(TDForumTopic *)topic;
- (void)openTopic:(TDForumTopic *)topic;

@end

@interface TGTopicsViewController (Reordering)

- (void)beginReordering;
- (void)endReordering;
- (void)moveTopicFromRow:(NSInteger)from toRow:(NSInteger)to;
- (void)sendPinnedTopicOrder:(NSArray *)ids;
- (NSArray *)pinnedTopicIdsFromTopics:(NSArray *)topics;
- (NSArray *)reconcilePinnedOrder:(NSArray *)localOrderIds withLatestTopics:(NSArray *)latestTopics;

@end

@interface TGTopicsViewController (TopicActions)

- (int32_t)topicIdOf:(TDForumTopic *)topic;
- (void)showError:(NSString *)message;
- (BOOL)topicIsMuted:(TDForumTopic *)topic;
- (NSInteger)pinnedCount;
- (void)showMenuForTopic:(TDForumTopic *)topic topicId:(int32_t)topicId;
- (void)anchorSheetToRowWithIdentifier:(NSString *)identifier;
- (void)appendMenuItemsForTopic:(TDForumTopic *)topic intoItems:(NSMutableArray *)items keys:(NSMutableArray *)keys;
- (void)runTopicAction:(NSString *)key;
- (void)openTopicInfoForTopic:(TDForumTopic *)topic topicId:(int32_t)topicId;
- (void)showPinLimitReachedAlert;
- (void)setTopic:(int32_t)topicId pinned:(BOOL)pin;
- (void)setTopic:(int32_t)topicId closed:(BOOL)close;
- (void)unmuteTopic:(int32_t)topicId;
- (void)markTopicRead:(int32_t)topicId;
- (void)copyLinkForTopic:(int32_t)topicId;
- (void)setGeneralTopicHidden:(BOOL)hide;
- (void)showMuteDurationsForTopic:(int32_t)topicId;
- (void)confirmDeleteTopic:(TDForumTopic *)topic fromRect:(CGRect)rect;
- (void)deleteTopic:(int32_t)topicId;

@end

@interface TGTopicsViewController (CreateAndRename)

- (void)beginCreatingTopic;
- (void)askTopicNameForEdit:(TDForumTopic *)topic;
- (NSArray *)availableIconChoices;
- (void)chooseIconForPendingName;
- (void)chooseIconForName:(NSString *)name editing:(BOOL)editing;
- (NSInteger)iconColourForName:(NSString *)name;
- (void)commitCreateWithName:(NSString *)name iconEmojiId:(int64_t)emojiId;
- (void)commitEditWithName:(NSString *)name changeIcon:(BOOL)changeIcon iconEmojiId:(int64_t)emojiId;

@end

@interface TGTopicsViewController (Rights)

- (void)loadRights;
- (BOOL)canEditTopic:(TDForumTopic *)topic;
- (BOOL)canDeleteTopic:(TDForumTopic *)topic;

@end

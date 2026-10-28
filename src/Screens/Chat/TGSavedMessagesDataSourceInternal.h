#import "TDLib.h"
#import "TGSavedMessagesDataSource.h"
#import "TGSavedMessagesViewController.h"

extern const CGFloat kSavedRowHeight;
extern const CGFloat kSavedAvatar;
extern const NSInteger kSavedTopicPage;
extern const NSInteger kSavedMessagePage;
extern const NSInteger kSavedScopeChats;
extern const NSInteger kSavedDeleteAlertTag;
extern const NSInteger kSavedRangeAlertTag;
extern const NSInteger kSavedReminderSheetTag;
extern const NSInteger kSavedModeSheetTag;
extern const NSInteger kSavedReminderMenuSheetTag;

NSArray *TGSavedScopeTitles(void);
NSString *TGSavedDate(NSTimeInterval unix);
NSString *TGSavedTopicTitle(TDSavedMessagesTopic *topic);

@interface TGSavedMessagesDataSource () <UIActionSheetDelegate, UIAlertViewDelegate>

@property (nonatomic, strong) NSArray<TDSavedMessagesTopic *> *topics;
@property (nonatomic, strong) NSArray<TDSavedMessagesTopic *> *topicHits;
@property (nonatomic, strong) NSArray *messageHits;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, assign) NSUInteger searchToken;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loadedOnce;
@property (nonatomic, assign) BOOL messagesLoading;
@property (nonatomic, assign) BOOL messagesLoadedOnce;
@property (nonatomic, assign) BOOL messagesCanLoadMore;
@property (nonatomic, assign) int64_t messagesNextId;
@property (nonatomic, strong) NSArray *reminders;
@property (nonatomic, assign) BOOL reordering;
@property (nonatomic, assign) BOOL orderDirty;
@property (nonatomic, strong) NSMutableDictionary *avatars;
@property (nonatomic, strong) NSMutableSet *avatarsRequested;
@property (nonatomic, strong) NSMutableSet *avatarChatIdsRequested;
@property (nonatomic, strong) NSMutableDictionary *chatFileIds;
@property (nonatomic, strong) NSMutableDictionary *specialAvatars;
@property (nonatomic, strong) TDSavedMessagesTopic *actionTopic;
@property (nonatomic, strong) NSDictionary *actionReminder;
@property (nonatomic, assign) int64_t rangeTopicId;
@property (nonatomic, assign) NSInteger rangeMinDate;
@property (nonatomic, assign) NSInteger rangeMaxDate;
@property (nonatomic, strong) UIView *rangeDayPanel;
@property (nonatomic, strong) UIDatePicker *rangeDayPicker;

- (void)redraw;
- (NSArray *)topicRows;
- (UIImage *)specialImageForKey:(NSString *)key;

@end

@interface TGSavedMessagesDataSource (Topics)

- (BOOL)topicsCanLoadMore;
- (void)reloadTopics;
- (void)applyCachedTopics;
- (void)applyTopics:(NSArray<TDSavedMessagesTopic *> *)topics;
- (NSArray *)topicsMatchingQuery:(NSString *)query;
- (NSInteger)pinnedCount;
- (void)beginReordering;
- (void)finishReordering;
- (void)moveTopicFrom:(NSInteger)from to:(NSInteger)to;
- (UIImage *)avatarForTopic:(TDSavedMessagesTopic *)topic;
- (NSString *)previewForTopic:(TDSavedMessagesTopic *)topic;
- (void)showTopicMenuForTopic:(TDSavedMessagesTopic *)topic identifier:(NSString *)identifier;
- (void)runTopicAction:(NSString *)key;
- (void)openTopic:(TDSavedMessagesTopic *)topic;

@end

@interface TGSavedMessagesDataSource (Messages)

- (void)reloadMessages;
- (void)loadMoreMessages;
- (void)reloadForScope;
- (void)selectScope:(NSInteger)scope;
- (void)openMessageWithId:(int64_t)messageId;
- (void)openSharedMediaForScope:(NSInteger)savedScope;
- (void)presentSavedChat:(UIViewController *)controller;

@end

@interface TGSavedMessagesDataSource (Reminders)

- (void)reloadReminders;
- (NSString *)titleForReminder:(NSDictionary *)reminder;
- (void)showReminders;
- (void)showReminderSheet:(UIActionSheet *)sheet;
- (void)deleteReminder:(NSDictionary *)reminder;

@end

@interface TGSavedMessagesDataSource (Menus)

- (void)showModeMenu;
- (void)showRangeSheet;
- (void)dismissRangeDayPicker;
- (void)commitRangeDayPicker;
- (void)clearConfirmedRange;
- (void)showError:(NSString *)message;

@end

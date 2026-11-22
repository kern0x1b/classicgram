#import <Foundation/Foundation.h>
#import "TGProfileContent.h"

@protocol TGProfileItem <NSObject>

@property (nonatomic, readonly, strong) id buttonsData;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, strong) id detailData;
@property (nonatomic, readonly, assign) BOOL hasUser;
@property (nonatomic, readonly, assign) NSInteger height;
@property (nonatomic, readonly, strong) id image;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly, assign) BOOL needsDownload;
@property (nonatomic, readonly, assign) BOOL noUser;
@property (nonatomic, readonly, assign) BOOL on;
@property (nonatomic, readonly, assign) BOOL plainDetail;
@property (nonatomic, readonly, assign) BOOL selectable;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGProfileBridge <NSObject>

- (TGProfileContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)isPlain;
- (NSString *)pageTitle;
- (NSString *)headerTitle;
- (NSString *)headerStatus;
- (long long)headerStatusDate;
- (NSString *)headerBadge;
- (NSString *)headerBadgeTone;
- (id)headerBadgeImage;
- (id)headerBadgeAnimation;
- (BOOL)headerVariantIsGroup;
- (long long)headerUserId;
- (long long)headerChatId;
- (BOOL)headerIsChat;
- (NSInteger)headerHeight;
- (BOOL)showsStory;
- (BOOL)showsPersonal;
- (BOOL)showsManage;
- (BOOL)showsMembers;
- (BOOL)showsDelete;
- (id)storyData;
- (NSString *)personalTitle;
- (BOOL)notificationsVisible;
- (BOOL)notificationsOn;
- (NSString *)sharedDetail;
- (BOOL)sharedBusy;
- (NSInteger)storyHeader;
- (double)storyFooter;
- (NSInteger)detailsHeader;
- (double)detailsFooter;
- (NSInteger)actionsHeader;
- (double)actionsFooter;
- (NSInteger)personalHeader;
- (double)personalFooter;
- (NSInteger)manageHeader;
- (double)manageFooter;
- (NSInteger)membersHeader;
- (double)membersFooter;
- (NSInteger)mediaHeader;
- (double)mediaFooter;
- (NSInteger)deleteHeader;
- (double)deleteFooter;
- (void)avatarPressed;
- (void)deleteContact;
- (void)notificationsChanged:(BOOL)value;
- (void)openPersonal;
- (void)photoLongPressed:(NSInteger)index point:(CGPoint)point;
- (void)photoPaged:(NSInteger)value;
- (void)photoRequested:(NSInteger)value;
- (void)sharedMediaTapped;
- (void)statusPressed;
- (void)selectItem:(id<TGProfileItem>)item;
- (void)toggleItem:(id<TGProfileItem>)item on:(BOOL)on;

@end

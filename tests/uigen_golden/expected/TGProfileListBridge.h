#import <Foundation/Foundation.h>
#import "TGProfileBridge.h"

@class NSDictionary;

@protocol TGProfileListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectDetailsModel:(NSDictionary *)model;
- (void)selectManageModel:(NSDictionary *)model;
- (void)setManageModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectMembersModel:(NSDictionary *)model;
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

@end

@interface TGProfileListItem : NSObject <TGProfileItem>

@property (nonatomic, strong) id buttonsData;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, strong) id detailData;
@property (nonatomic, assign) BOOL hasUser;
@property (nonatomic, assign) NSInteger height;
@property (nonatomic, strong) id image;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, copy) NSString *key;
@property (nonatomic, assign) BOOL needsDownload;
@property (nonatomic, assign) BOOL noUser;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, assign) BOOL plainDetail;
@property (nonatomic, assign) BOOL selectable;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGProfileListBridge : NSObject <TGProfileBridge>

@property (nonatomic, weak) id<TGProfileListHandler> handler;
@property (nonatomic, copy) NSArray *actionsModels;
@property (nonatomic, copy) NSArray *detailsModels;
@property (nonatomic, copy) NSArray *manageModels;
@property (nonatomic, copy) NSArray *membersModels;
@property (nonatomic, copy) NSArray *photosModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

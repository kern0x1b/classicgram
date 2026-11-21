#import <Foundation/Foundation.h>
#import "TGProfileContent.h"

@protocol TGProfileItem <NSObject>

@property (nonatomic, readonly, strong) id buttonsData;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, strong) id detailData;
@property (nonatomic, readonly, assign) BOOL hasUser;
@property (nonatomic, readonly, assign) NSInteger height;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, copy) NSString *key;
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
- (id)headerView;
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
- (void)deleteContact;
- (void)notificationsChanged:(BOOL)value;
- (void)openPersonal;
- (void)sharedMediaTapped;
- (void)selectItem:(id<TGProfileItem>)item;
- (void)toggleItem:(id<TGProfileItem>)item on:(BOOL)on;

@end

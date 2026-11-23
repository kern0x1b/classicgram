#import <Foundation/Foundation.h>
#import "TGContactsContent.h"

@protocol TGContactsItem <NSObject>

@property (nonatomic, readonly, assign) BOOL canDelete;
@property (nonatomic, readonly, assign) NSInteger groupIndex;
@property (nonatomic, readonly, strong) id rowData;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGContactsBridge <NSObject>

- (TGContactsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)hasBanner;
- (NSString *)bannerTitle;
- (BOOL)showsActions;
- (BOOL)showsLink;
- (BOOL)hasLeadingSections;
- (NSArray *)indexTitles;
- (BOOL)showsSort;
- (void)bannerPressed;
- (void)contactLinkTapped;
- (void)inviteFriendsTapped;
- (void)newChannelTapped;
- (void)newGroupTapped;
- (void)reloadContacts;
- (void)searchChanged:(NSString *)value;
- (void)sortTapped;
- (void)selectItem:(id<TGContactsItem>)item;
- (void)longPressItem:(id<TGContactsItem>)item;
- (void)displayItem:(id<TGContactsItem>)item;
- (void)endDisplayItem:(id<TGContactsItem>)item;
- (void)removeItem:(id<TGContactsItem>)item;

@end

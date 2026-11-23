#import <Foundation/Foundation.h>
#import "TGContactsBridge.h"

@class TGContactRowData;

@protocol TGContactsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGContactRowData *)model;
- (void)longPressModel:(TGContactRowData *)model;
- (void)displayModel:(TGContactRowData *)model;
- (void)endDisplayModel:(TGContactRowData *)model;
- (void)removeModel:(TGContactRowData *)model;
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

@end

@interface TGContactsListItem : NSObject <TGContactsItem>

@property (nonatomic, assign) BOOL canDelete;
@property (nonatomic, assign) NSInteger groupIndex;
@property (nonatomic, strong) id rowData;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) TGContactRowData *model;

@end

@interface TGContactsListBridge : NSObject <TGContactsBridge>

@property (nonatomic, weak) id<TGContactsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

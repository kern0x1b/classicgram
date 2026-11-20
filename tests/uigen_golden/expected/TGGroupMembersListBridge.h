#import <Foundation/Foundation.h>
#import "TGGroupMembersBridge.h"

@class NSDictionary;

@protocol TGGroupMembersListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (void)longPressModel:(NSDictionary *)model;
- (NSString *)screenTitle;
- (NSArray *)modeTitles;
- (NSInteger)mode;
- (NSString *)sectionCaption;
- (BOOL)hasManageActions;
- (BOOL)isLoading;
- (BOOL)loadFailed;
- (BOOL)hasMoreMembers;
- (void)loadMoreMembers;
- (void)manageTapped;
- (void)searchChanged:(NSString *)value;
- (void)selectMode:(NSInteger)value;

@end

@interface TGGroupMembersListItem : NSObject <TGGroupMembersItem>

@property (nonatomic, assign) long long avatarId;
@property (nonatomic, assign) BOOL chatOffline;
@property (nonatomic, assign) BOOL chatOnline;
@property (nonatomic, copy) NSString *emptyHelp;
@property (nonatomic, copy) NSString *emptyTitle;
@property (nonatomic, assign) BOOL isEmpty;
@property (nonatomic, assign) BOOL isRetry;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) BOOL offline;
@property (nonatomic, assign) BOOL online;
@property (nonatomic, copy) NSString *role;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGGroupMembersListBridge : NSObject <TGGroupMembersBridge>

@property (nonatomic, weak) id<TGGroupMembersListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

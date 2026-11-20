#import <Foundation/Foundation.h>
#import "TGNewGroupMembersBridge.h"

@class TDUser;

@protocol TGNewGroupMembersListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDUser *)model;
- (BOOL)isSelectedModel:(TDUser *)model;

@end

@interface TGNewGroupMembersListItem : NSObject <TGNewGroupMembersItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) TDUser *model;

@end

@interface TGNewGroupMembersListBridge : NSObject <TGNewGroupMembersBridge>

@property (nonatomic, weak) id<TGNewGroupMembersListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

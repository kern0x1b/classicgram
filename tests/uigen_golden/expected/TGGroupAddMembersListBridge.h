#import <Foundation/Foundation.h>
#import "TGGroupAddMembersBridge.h"

@class TDUser;

@protocol TGGroupAddMembersListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDUser *)model;
- (BOOL)isSelectedModel:(TDUser *)model;
- (BOOL)canAdd;
- (NSString *)statusText;
- (BOOL)isSearching;
- (void)addPicked;
- (void)setSearchText:(NSString *)value;

@end

@interface TGGroupAddMembersListItem : NSObject <TGGroupAddMembersItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TDUser *model;

@end

@interface TGGroupAddMembersListBridge : NSObject <TGGroupAddMembersBridge>

@property (nonatomic, weak) id<TGGroupAddMembersListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

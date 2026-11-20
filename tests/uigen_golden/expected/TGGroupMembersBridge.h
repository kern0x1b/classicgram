#import <Foundation/Foundation.h>
#import "TGGroupMembersContent.h"

@protocol TGGroupMembersItem <NSObject>

@property (nonatomic, readonly, assign) long long avatarId;
@property (nonatomic, readonly, assign) BOOL chatOffline;
@property (nonatomic, readonly, assign) BOOL chatOnline;
@property (nonatomic, readonly, copy) NSString *emptyHelp;
@property (nonatomic, readonly, copy) NSString *emptyTitle;
@property (nonatomic, readonly, assign) BOOL isEmpty;
@property (nonatomic, readonly, assign) BOOL isRetry;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, assign) BOOL offline;
@property (nonatomic, readonly, assign) BOOL online;
@property (nonatomic, readonly, copy) NSString *role;
@property (nonatomic, readonly, copy) NSString *subtitle;

@end

@protocol TGGroupMembersBridge <NSObject>

- (TGGroupMembersContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)selectItem:(id<TGGroupMembersItem>)item;
- (void)longPressItem:(id<TGGroupMembersItem>)item;

@end

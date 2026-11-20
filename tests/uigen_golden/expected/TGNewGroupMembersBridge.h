#import <Foundation/Foundation.h>
#import "TGNewGroupMembersContent.h"

@protocol TGNewGroupMembersItem <NSObject>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGNewGroupMembersBridge <NSObject>

- (TGNewGroupMembersContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGNewGroupMembersItem>)item;

@end

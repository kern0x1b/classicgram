#import <Foundation/Foundation.h>
#import "TGGroupAddMembersContent.h"

@protocol TGGroupAddMembersItem <NSObject>

@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGGroupAddMembersBridge <NSObject>

- (TGGroupAddMembersContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)canAdd;
- (NSString *)statusText;
- (BOOL)isSearching;
- (void)addPicked;
- (void)setSearchText:(NSString *)value;
- (void)selectItem:(id<TGGroupAddMembersItem>)item;

@end

#import <Foundation/Foundation.h>
#import "TGCloseFriendsContent.h"

@protocol TGCloseFriendsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGCloseFriendsBridge <NSObject>

- (TGCloseFriendsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)commit:(void (^)(NSError *error))completion;
- (NSString *)captionText;
- (void)selectItem:(id<TGCloseFriendsItem>)item;

@end

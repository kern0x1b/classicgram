#import <Foundation/Foundation.h>
#import "TGChatLinksContent.h"

@protocol TGChatLinksItem <NSObject>

@property (nonatomic, readonly, copy) NSString *linkId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGChatLinksBridge <NSObject>

- (TGChatLinksContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)createLink;
- (void)deleteLinkAt:(NSInteger)value;
- (void)selectItem:(id<TGChatLinksItem>)item;

@end

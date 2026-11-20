#import <Foundation/Foundation.h>
#import "TGLinkJoinsContent.h"

@protocol TGLinkJoinsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGLinkJoinsBridge <NSObject>

- (TGLinkJoinsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)headerText;
- (BOOL)hasMore;
- (void)loadMore;
- (void)selectItem:(id<TGLinkJoinsItem>)item;

@end

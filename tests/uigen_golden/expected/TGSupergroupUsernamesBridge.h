#import <Foundation/Foundation.h>
#import "TGSupergroupUsernamesContent.h"

@protocol TGSupergroupUsernamesItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) NSInteger position;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGSupergroupUsernamesBridge <NSObject>

- (TGSupergroupUsernamesContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)activeHeader;
- (NSString *)disabledHeader;
- (BOOL)hasDisabled;
- (void)selectItem:(id<TGSupergroupUsernamesItem>)item;

@end

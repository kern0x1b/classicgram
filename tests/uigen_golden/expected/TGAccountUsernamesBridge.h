#import <Foundation/Foundation.h>
#import "TGAccountUsernamesContent.h"

@protocol TGAccountUsernamesItem <NSObject>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *username;

@end

@protocol TGAccountUsernamesBridge <NSObject>

- (TGAccountUsernamesContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)activeHeader;
- (NSString *)disabledHeader;
- (BOOL)hasDisabled;
- (void)selectItem:(id<TGAccountUsernamesItem>)item;

@end

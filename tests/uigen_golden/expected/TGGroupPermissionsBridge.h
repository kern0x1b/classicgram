#import <Foundation/Foundation.h>
#import "TGGroupPermissionsContent.h"

@protocol TGGroupPermissionsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGGroupPermissionsBridge <NSObject>

- (TGGroupPermissionsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)commit:(void (^)(NSError *error))completion;
- (void)toggleItem:(id<TGGroupPermissionsItem>)item on:(BOOL)on;

@end

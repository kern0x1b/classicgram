#import <Foundation/Foundation.h>
#import "TGProfilePermissionsScreen.h"

@class TGProfilePermissionsController;

@interface TGProfilePermissionsDataSource : NSObject <TGProfilePermissionsScreenSource>

@property (nonatomic, weak) TGProfilePermissionsController *controller;
@property (nonatomic, assign, readonly) BOOL loaded;

- (void)loadWithCompletion:(void (^)(BOOL failed))completion;
- (void)saveWithCompletion:(void (^)(BOOL ok))completion;

@end

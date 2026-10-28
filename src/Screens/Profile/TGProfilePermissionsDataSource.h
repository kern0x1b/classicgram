#import <Foundation/Foundation.h>
#import "TGProfilePermissionsScreen.h"

@class TDError;
@class TGProfilePermissionsController;

@interface TGProfilePermissionsDataSource : NSObject <TGProfilePermissionsScreenSource>

@property (nonatomic, weak) TGProfilePermissionsController *controller;
@property (nonatomic, assign, readonly) BOOL loaded;

- (void)loadWithCompletion:(void (^)(TDError *error))completion;
- (void)saveWithCompletion:(void (^)(TDError *error))completion;

@end

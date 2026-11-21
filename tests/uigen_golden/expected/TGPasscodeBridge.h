#import <Foundation/Foundation.h>
#import "TGPasscodeContent.h"

@protocol TGPasscodeBridge <NSObject>

- (TGPasscodeContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)isPasscodeSet;
- (BOOL)isSimplePasscode;
- (NSInteger)autoLockSeconds;
- (void)changePasscode;
- (void)setAutoLockSeconds:(NSInteger)value;
- (void)setPasscodeLockOn:(BOOL)value;
- (void)setSimplePasscodeOn:(BOOL)value;

@end

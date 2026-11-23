#import <Foundation/Foundation.h>
#import "TGPasscodeBridge.h"

@interface TGPasscodeDataSource : NSObject <TGPasscodeBridge>

@property (nonatomic, assign) BOOL passcodeSet;
@property (nonatomic, assign) BOOL simple;
@property (nonatomic, assign) NSInteger autoLockSeconds;
@property (nonatomic, copy) void (^onSetPasscodeLock)(BOOL on);
@property (nonatomic, copy) void (^onSetSimplePasscode)(BOOL on);
@property (nonatomic, copy) void (^onSetAutoLockSeconds)(NSInteger seconds);
@property (nonatomic, copy) void (^onChangePasscode)(void);

@end

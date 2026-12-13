#import <Foundation/Foundation.h>
#import "TGClientAccountStorage.h"

// The storage layer's answers to the TDLib client. App hands this object to TGClient at launch.
@interface TGAccountStorage : NSObject <TGClientAccountStorage>

+ (instancetype)shared;

// The location a given account slot uses. The client reads the current one through the protocol;
// the host test compares this with the directory the disk cache keeps for the same account.
+ (TGAccountStorageLocation *)locationForSlot:(NSInteger)slot;

@end

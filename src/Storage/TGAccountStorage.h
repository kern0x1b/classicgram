#import <Foundation/Foundation.h>
#import "TGClientAccountStorage.h"

@interface TGAccountStorage : NSObject <TGClientAccountStorage>

+ (instancetype)shared;

+ (TGAccountStorageLocation *)locationForSlot:(NSInteger)slot;

@end

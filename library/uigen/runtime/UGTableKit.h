#import <Foundation/Foundation.h>
#import "UGTableEnvironment.h"

@interface UGTableKit : NSObject

+ (void)setEnvironment:(id<UGTableEnvironment>)environment;
+ (id<UGTableEnvironment>)environment;

@end

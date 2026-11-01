#import <Foundation/Foundation.h>
#import "TYTableEnvironment.h"

@interface TYToyEnvironment : NSObject <TYTableEnvironment>

@property (nonatomic, strong) NSMutableArray *alerts;
@property (nonatomic, strong) NSMutableArray *toasts;

@end

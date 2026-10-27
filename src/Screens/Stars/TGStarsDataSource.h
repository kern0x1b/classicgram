#import <Foundation/Foundation.h>
#import "TGStarsScreen.h"

@class TGStarsViewController;

@interface TGStarsDataSource : NSObject <TGStarsScreenSource>

@property (nonatomic, weak) TGStarsViewController *controller;

@end

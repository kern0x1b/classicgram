#import <Foundation/Foundation.h>
#import "TGPasscodeScreen.h"

@class TGTableScreenController;

@interface TGPasscodeDataSource : NSObject <TGPasscodeScreenSource>

@property (nonatomic, weak) TGTableScreenController *controller;

@end

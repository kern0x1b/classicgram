#import <Foundation/Foundation.h>
#import "TGBotVerificationScreen.h"

@class TGTableScreenController;

@interface TGBotVerificationDataSource : NSObject <TGBotVerificationScreenSource>

@property (nonatomic, weak) TGTableScreenController *controller;

@end

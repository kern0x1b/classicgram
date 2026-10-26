#import <Foundation/Foundation.h>
#import "TGAgeVerificationScreen.h"

@class TGTableScreenController;

@interface TGAgeVerificationDataSource : NSObject <TGAgeVerificationScreenSource>

@property (nonatomic, weak) TGTableScreenController *controller;

@end

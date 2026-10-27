#import <Foundation/Foundation.h>
#import "TGProfileScreen.h"

@class TGProfileViewController;

@interface TGProfileDataSource : NSObject <TGProfileScreenSource>

@property (nonatomic, weak) TGProfileViewController *controller;

@end

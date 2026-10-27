#import <UIKit/UIKit.h>
#import "TGSessionsScreen.h"
#import "TGSessionDetailViewController.h"

@class TGTableScreenController;

@interface TGSessionsDataSource : NSObject <TGSessionsScreenSource, TGSessionDetailDelegate>

@property (nonatomic, weak) TGTableScreenController *controller;

- (void)reload;
- (void)appear;
- (void)disappear;

@end

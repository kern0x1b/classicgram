#import <Foundation/Foundation.h>
#import "TGFrozenAccountScreen.h"

@class TGTableScreenController;

@interface TGFrozenAccountDataSource : NSObject <TGFrozenAccountScreenSource>

@property (nonatomic, weak) TGTableScreenController *controller;
@property (nonatomic, copy, readonly) NSString *appealFooterText;

- (void)refreshAppealFooterText;

@end

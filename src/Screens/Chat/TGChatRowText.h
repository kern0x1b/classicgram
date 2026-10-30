#import <Foundation/Foundation.h>
#import "TGFileStatusView.h"

@class TGMessagePresentation;

NSString *TGPinnedDescriptor(TGMessagePresentation *target);
TGFileStatusKind TGFileStatusKindForState(NSDictionary *state, BOOL playable, BOOL playing);
NSString *TGClockText(NSInteger seconds);

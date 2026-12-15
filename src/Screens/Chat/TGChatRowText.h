#import <Foundation/Foundation.h>
#import "TGFileStatusView.h"

@class TGMessagePresentation;

NSString *TGPinnedDescriptor(TGMessagePresentation *target);
TGFileStatusKind TGFileStatusKindForState(NSDictionary *state, BOOL playable, BOOL playing);
TGFileStatusKind TGMediaStatusKindForMessage(TGMessagePresentation *m, NSDictionary *state);
NSString *TGMediaBadgeTextForMessage(TGMessagePresentation *m, NSDictionary *state);
NSString *TGFormatByteCount(long long bytes);
NSString *TGClockText(NSInteger seconds);

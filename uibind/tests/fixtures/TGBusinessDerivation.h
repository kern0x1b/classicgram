#import <Foundation/Foundation.h>
#import "TDLib.h"

TDBusinessLocation *_Nullable TGBusinessLocationInput(NSString *_Nullable address, double latitude, double longitude, BOOL hasPoint);
void TGBusinessLocationContentFromLocation(TDBusinessLocation *_Nullable location, NSString *_Nullable *_Nonnull addressText, BOOL *_Nonnull hasPoint, double *_Nonnull latitude, double *_Nonnull longitude);

#import <Foundation/Foundation.h>
#import "TGBusinessLocationContent.h"

@protocol TGBusinessLocationBridge <NSObject>

- (TGBusinessLocationContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)saveAddress:(NSString *)addressText latitude:(double)latitude longitude:(double)longitude hasPoint:(BOOL)hasPoint completion:(void (^)(NSError *error))completion;
- (BOOL)deleteRowShownWithAddressText:(NSString *)addressText hasPoint:(BOOL)hasPoint;
- (void)clearLocation;
- (void)pickedLocation:(double)latitude longitude:(double)longitude;
- (void)setAddressText:(NSString *)value;
- (void)setPointOff;

@end

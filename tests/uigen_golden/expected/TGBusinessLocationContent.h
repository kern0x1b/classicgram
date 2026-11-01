#import <Foundation/Foundation.h>

@interface TGBusinessLocationContent : NSObject

@property (nonatomic, copy) NSString *addressText;
@property (nonatomic, assign) BOOL hasPoint;
@property (nonatomic, assign) double latitude;
@property (nonatomic, assign) double longitude;

@end

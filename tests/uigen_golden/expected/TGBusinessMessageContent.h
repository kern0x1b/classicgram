#import <Foundation/Foundation.h>

@interface TGBusinessMessageContent : NSObject

@property (nonatomic, copy) NSArray *enabled;
@property (nonatomic, copy) NSArray *message;
@property (nonatomic, copy) NSArray *recipients;
@property (nonatomic, copy) NSArray *schedule;

@end

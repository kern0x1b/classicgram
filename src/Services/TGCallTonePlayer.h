#import <Foundation/Foundation.h>

@interface TGCallTonePlayer : NSObject

- (instancetype)initWithOutgoing:(BOOL)outgoing;

- (void)startRinging;
- (void)playEnd;
- (void)stop;

@end

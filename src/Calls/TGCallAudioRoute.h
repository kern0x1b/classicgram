#import <Foundation/Foundation.h>

@class TGCall;

@interface TGCallAudioRoute : NSObject

- (instancetype)initWithCall:(TGCall *)call;

@property (nonatomic, readonly) BOOL speakerOn;
@property (nonatomic, copy) void (^onSpeakerChanged)(BOOL speakerOn);

- (void)setSpeakerOn:(BOOL)speakerOn;
- (void)updateProximity;
- (void)setProximityEnabled:(BOOL)enabled;
- (void)reset;

@end

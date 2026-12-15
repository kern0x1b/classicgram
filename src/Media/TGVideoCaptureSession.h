#import <Foundation/Foundation.h>

#import "TGVideoRecorder.h"

@interface TGVideoCaptureSession : NSObject

- (instancetype)initWithMode:(TGVideoRecorderMode)mode;

@property (nonatomic, readonly) TGVideoRecorder *recorder;
@property (nonatomic, readonly) BOOL prepared;
@property (nonatomic, assign) BOOL startWhenReady;

- (void)prepare;
- (void)stop;
- (void)startRecording;
- (void)toggleRecording;

@end

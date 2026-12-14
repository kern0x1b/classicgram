#import "TGVideoCaptureSession.h"

@implementation TGVideoCaptureSession

- (instancetype)initWithMode:(TGVideoRecorderMode)mode {
	self = [super init];
	if (self == nil)
		return nil;
	_recorder = [[TGVideoRecorder alloc] initWithMode:mode];
	return self;
}

- (void)prepare {
	if (_prepared)
		return;
	_prepared = YES;
	[_recorder prepare];
}

- (void)stop {
	if (!_prepared)
		return;
	_prepared = NO;
	[_recorder teardown];
}

- (void)startRecording {
	if (!_prepared)
		[self prepare];
	_startWhenReady = NO;
	[_recorder startRecording];
}

- (void)toggleRecording {
	if (_recorder.recording)
		[_recorder stopRecording];
	else
		[self startRecording];
}

@end

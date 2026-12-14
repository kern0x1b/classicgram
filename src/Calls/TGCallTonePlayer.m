#import "TGCallTonePlayer.h"

#import <math.h>
#import <stdlib.h>
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import "TGLazyFramework.h"
#import "TGCall.h"

static const double kToneRate = 8000.0;
static const NSTimeInterval kVibrateInterval = 3.6;

@interface TGCallTonePlayer ()

@property (nonatomic, assign) BOOL outgoing;
@property (nonatomic, strong) AVAudioPlayer *player;
@property (nonatomic, strong) NSTimer *vibrateTimer;
@property (nonatomic, assign) BOOL finished;

@end

static void TGCallToneAppend(NSMutableData *samples, double freqA, double freqB,
	double seconds, double rate) {
	NSInteger count = (NSUInteger)(seconds * rate);
	int16_t *buffer = (int16_t *)malloc(count * sizeof(int16_t));
	if (buffer == NULL)
		return;
	for (NSInteger i = 0; i < count; i++) {
		double t = (double)i / rate;
		double value = 0.0;
		if (freqA > 0.0)
			value += sin(2.0 * M_PI * freqA * t);
		if (freqB > 0.0)
			value += sin(2.0 * M_PI * freqB * t);
		if (freqA > 0.0 && freqB > 0.0)
			value *= 0.5;
		double fade = 1.0;
		double fadeSamples = rate * 0.005;
		if (i < fadeSamples)
			fade = (double)i / fadeSamples;
		else if (count > (NSUInteger)fadeSamples && i > count - (NSUInteger)fadeSamples)
			fade = (double)(count - i) / fadeSamples;
		buffer[i] = (int16_t)(value * fade * 9000.0);
	}
	[samples appendBytes:buffer length:count * sizeof(int16_t)];
	free(buffer);
}

static void TGCallToneAppendSilence(NSMutableData *samples, double seconds, double rate) {
	NSInteger count = (NSUInteger)(seconds * rate);
	NSInteger bytes = count * sizeof(int16_t);
	[samples increaseLengthBy:bytes];
}

static NSData *TGCallToneWrap(NSData *samples, double rate) {
	uint32_t sampleRate = (uint32_t)rate;
	uint32_t dataSize = (uint32_t)[samples length];
	uint32_t byteRate = sampleRate * 2;
	NSMutableData *wav = [NSMutableData dataWithCapacity:dataSize + 44];
	uint32_t chunkSize = dataSize + 36;
	uint32_t sixteen = 16;
	uint16_t one = 1;
	uint16_t bits = 16;
	uint16_t align = 2;
	[wav appendBytes:"RIFF" length:4];
	[wav appendBytes:&chunkSize length:4];
	[wav appendBytes:"WAVEfmt " length:8];
	[wav appendBytes:&sixteen length:4];
	[wav appendBytes:&one length:2];
	[wav appendBytes:&one length:2];
	[wav appendBytes:&sampleRate length:4];
	[wav appendBytes:&byteRate length:4];
	[wav appendBytes:&align length:2];
	[wav appendBytes:&bits length:2];
	[wav appendBytes:"data" length:4];
	[wav appendBytes:&dataSize length:4];
	[wav appendData:samples];
	return wav;
}

@implementation TGCallTonePlayer

- (instancetype)initWithOutgoing:(BOOL)outgoing {
	self = [super init];
	if (self != nil)
		_outgoing = outgoing;
	return self;
}

- (void)dealloc {
	[self stop];
}

- (void)play:(NSData *)data loop:(BOOL)loop volume:(float)volume {
	[self stop];
	if (data == nil)
		return;
	[[TGCall shared] activateToneAudioSession];
	AVAudioPlayer *player = [[TGAVClass(AVAudioPlayer) alloc] initWithData:data error:NULL];
	if (player == nil)
		return;
	player.numberOfLoops = loop ? -1 : 0;
	player.volume = volume;
	[player prepareToPlay];
	[player play];
	self.player = player;
}

- (void)startRinging {
	if (self.player != nil || self.finished)
		return;

	NSMutableData *samples = [NSMutableData data];
	if (self.outgoing) {
		TGCallToneAppend(samples, 425.0, 0.0, 1.0, kToneRate);
		TGCallToneAppendSilence(samples, 3.0, kToneRate);
	} else {
		TGCallToneAppend(samples, 440.0, 480.0, 1.2, kToneRate);
		TGCallToneAppendSilence(samples, 2.4, kToneRate);
	}
	[self play:TGCallToneWrap(samples, kToneRate) loop:YES volume:self.outgoing ? 0.5f : 1.0f];

	if (!self.outgoing && self.vibrateTimer == nil) {
		AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);
		self.vibrateTimer = [NSTimer scheduledTimerWithTimeInterval:kVibrateInterval
															 target:self
														   selector:@selector(vibrate)
														   userInfo:nil
															repeats:YES];
	}
}

- (void)vibrate {
	if (self.player == nil)
		return;
	AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);
}

- (void)playEnd {
	if (self.finished)
		return;
	[self stop];
	self.finished = YES;
	NSMutableData *samples = [NSMutableData data];
	for (NSInteger i = 0; i < 3; i++) {
		TGCallToneAppend(samples, 425.0, 0.0, 0.2, kToneRate);
		TGCallToneAppendSilence(samples, 0.2, kToneRate);
	}
	[self play:TGCallToneWrap(samples, kToneRate) loop:NO volume:0.6f];
}

- (void)stop {
	[self.vibrateTimer invalidate];
	self.vibrateTimer = nil;
	if (self.player != nil) {
		[self.player stop];
		self.player = nil;
	}
}

@end

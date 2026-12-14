#import "TGCallAudioRoute.h"

#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>
#import "TGCall.h"
#import "TGLazyFramework.h"
#import "TGNotificationCatalog.h"

@interface TGCallAudioRoute ()

@property (nonatomic, weak) TGCall *call;
@property (nonatomic, assign) BOOL proximityWasEnabled;
@property (nonatomic, strong) id routeChangeObserverToken;

@end

@implementation TGCallAudioRoute

- (instancetype)initWithCall:(TGCall *)call {
	self = [super init];
	if (self == nil)
		return nil;
	_call = call;
	__weak typeof(self) weakSelf = self;
	_routeChangeObserverToken = [TGAVAudioSessionRouteChange observeObject:nil queue:nil block:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf audioRouteDidChange];
	}];
	return self;
}

- (void)dealloc {
	if (_routeChangeObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_routeChangeObserverToken];
}

- (BOOL)established {
	return self.call.state == TGCallStateEstablished;
}

- (void)notifySpeakerChanged {
	if (self.onSpeakerChanged)
		self.onSpeakerChanged(self.speakerOn);
}

- (void)setSpeakerOn:(BOOL)speakerOn {
	_speakerOn = speakerOn;
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	[session overrideOutputAudioPort:(speakerOn
											  ? AVAudioSessionPortOverrideSpeaker
											  : AVAudioSessionPortOverrideNone)
							   error:nil];
	if (self.established)
		[self setProximityEnabled:!speakerOn];
	else
		[self setProximityEnabled:NO];
	[self notifySpeakerChanged];
}

- (void)updateProximity {
	[self setProximityEnabled:!self.speakerOn];
}

- (void)audioRouteDidChange {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	BOOL speaker = NO;
	for (AVAudioSessionPortDescription *output in session.currentRoute.outputs)
		if ([output.portType isEqualToString:TGAVString(AVAudioSessionPortBuiltInSpeaker)])
			speaker = YES;
	_speakerOn = speaker;
	if (self.established)
		[self setProximityEnabled:!speaker];
	[self notifySpeakerChanged];
}

- (void)setProximityEnabled:(BOOL)enabled {
	UIDevice *device = [UIDevice currentDevice];
	if (![device respondsToSelector:@selector(setProximityMonitoringEnabled:)])
		return;
	if (enabled && !self.proximityWasEnabled) {
		device.proximityMonitoringEnabled = YES;
		self.proximityWasEnabled = YES;
	} else if (!enabled && self.proximityWasEnabled) {
		device.proximityMonitoringEnabled = NO;
		self.proximityWasEnabled = NO;
	}
}

- (void)reset {
	if (_speakerOn) {
		_speakerOn = NO;
		AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
		[session overrideOutputAudioPort:AVAudioSessionPortOverrideNone error:nil];
	}
	[self setProximityEnabled:NO];
}

@end

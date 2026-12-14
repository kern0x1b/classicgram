#import "TGAudioSession.h"
#import "TGLazyFramework.h"

@interface TGAudioSession ()
@property (nonatomic, strong) NSMapTable *modesByUser;
@property (nonatomic, assign) BOOL active;
@end

@implementation TGAudioSession

+ (instancetype)shared {
	static TGAudioSession *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		shared = [[TGAudioSession alloc] init];
	});
	return shared;
}

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	_modesByUser = [NSMapTable weakToStrongObjectsMapTable];
	return self;
}

- (BOOL)setMode:(TGAudioSessionMode)mode forUser:(id)user {
	if (!user)
		return NO;
	if (mode == TGAudioSessionModeInactive)
		[self.modesByUser removeObjectForKey:user];
	else
		[self.modesByUser setObject:@(mode) forKey:user];
	return [self apply];
}

- (TGAudioSessionMode)requestedMode {
	TGAudioSessionMode mode = TGAudioSessionModeInactive;
	for (NSNumber *value in [self.modesByUser objectEnumerator]) {
		if (value.integerValue > mode)
			mode = (TGAudioSessionMode)value.integerValue;
	}
	return mode;
}

- (BOOL)apply {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	TGAudioSessionMode mode = [self requestedMode];

	if (mode == TGAudioSessionModeInactive) {
		if (!self.active)
			return YES;
		self.active = NO;
		return [session setActive:NO error:nil];
	}

	BOOL applied = NO;
	switch (mode) {
		case TGAudioSessionModePlayback:
			applied = [session setCategory:TGAVString(AVAudioSessionCategoryPlayback) error:nil];
			break;
		case TGAudioSessionModeRecording:
			applied = [session setCategory:TGAVString(AVAudioSessionCategoryPlayAndRecord) error:nil];
			break;
		case TGAudioSessionModeCall:
			applied = [session setCategory:TGAVString(AVAudioSessionCategoryPlayAndRecord)
							   withOptions:AVAudioSessionCategoryOptionAllowBluetooth
									 error:nil];
			if (applied)
				applied = [session setMode:TGAVString(AVAudioSessionModeVoiceChat) error:nil];
			break;
		case TGAudioSessionModeInactive:
			break;
	}
	if (!applied)
		return NO;
	applied = [session setActive:YES error:nil];
	self.active = applied;
	return applied;
}

- (void)setSpeakerOverride:(BOOL)speaker {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	[session overrideOutputAudioPort:(speaker ? AVAudioSessionPortOverrideSpeaker
											  : AVAudioSessionPortOverrideNone)
							   error:nil];
}

- (BOOL)isSpeakerRouted {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	for (AVAudioSessionPortDescription *output in session.currentRoute.outputs)
		if ([output.portType isEqualToString:TGAVString(AVAudioSessionPortBuiltInSpeaker)])
			return YES;
	return NO;
}

- (BOOL)inputIsAvailable {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	if (![session respondsToSelector:@selector(inputIsAvailable)])
		return YES;
	return session.inputIsAvailable;
}

- (BOOL)recordPermissionSupported {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	return [session respondsToSelector:@selector(recordPermission)];
}

- (AVAudioSessionRecordPermission)recordPermission {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	return session.recordPermission;
}

- (void)requestRecordPermission:(void (^)(BOOL granted))completion {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	if (![session respondsToSelector:@selector(requestRecordPermission:)])
		return;
	[session requestRecordPermission:completion];
}

@end

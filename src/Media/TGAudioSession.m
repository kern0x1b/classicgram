#import "TGAudioSession.h"
#import "TGCall.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>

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

- (void)setMode:(TGAudioSessionMode)mode forUser:(id)user {
	if (!user)
		return;
	if (mode == TGAudioSessionModeInactive)
		[self.modesByUser removeObjectForKey:user];
	else
		[self.modesByUser setObject:@(mode) forKey:user];
	[self apply];
}

- (TGAudioSessionMode)requestedMode {
	TGAudioSessionMode mode = TGAudioSessionModeInactive;
	for (NSNumber *value in [[self.modesByUser objectEnumerator] allObjects]) {
		if (value.integerValue > mode)
			mode = (TGAudioSessionMode)value.integerValue;
	}
	return mode;
}

- (void)apply {
	AVAudioSession *session = [TGAVClass(AVAudioSession) sharedInstance];
	TGAudioSessionMode mode = [self requestedMode];

	if (mode == TGAudioSessionModeInactive) {
		if (!self.active)
			return;
		self.active = NO;
		TGCallState call = [TGCall shared].state;
		if (call == TGCallStateNone || call == TGCallStateEnded || call == TGCallStateFailed)
			[session setActive:NO error:nil];
		return;
	}

	if (mode == TGAudioSessionModePlayback)
		[session setCategory:TGAVString(AVAudioSessionCategoryPlayback) error:nil];
	else
		[session setCategory:TGAVString(AVAudioSessionCategoryPlayAndRecord) error:nil];
	[session setActive:YES error:nil];
	self.active = YES;
}

@end

#import "TGMusicPlayer.h"
#import "TGNotificationCatalog.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAudioSession.h"
#import "TGFileDownloadService.h"
#import "TGMusicRemoteControl.h"
#import "TGMusicNowPlaying.h"
#import "TGMusicDecoder.h"
#import "TGMusicQueue.h"
#import "TGMusicPlaylistLoader.h"
#import "TGPreferenceFlags.h"
#import <AVFoundation/AVFoundation.h>
#import <MediaPlayer/MediaPlayer.h>
#import "TDLib.h"
#import "TGFriendlyError.h"

NSString *const TGMusicPlayerStateChangedNotification = @"TGMusicPlayerStateChangedNotification";
NSString *const TGMusicPlayerProgressNotification = @"TGMusicPlayerProgressNotification";

NSString *const TGMusicTrackMessageId = @"messageId";
NSString *const TGMusicTrackChatId = @"chatId";
NSString *const TGMusicTrackFileId = @"fileId";
NSString *const TGMusicTrackTitle = @"title";
NSString *const TGMusicTrackPerformer = @"performer";
NSString *const TGMusicTrackFileName = @"fileName";
NSString *const TGMusicTrackDuration = @"duration";
NSString *const TGMusicTrackIsVoice = @"voice";
NSString *const TGMusicTrackSender = @"sender";
NSString *const TGMusicTrackDate = @"date";
NSString *const TGMusicTrackAlbumCoverId = @"albumCoverId";
NSString *const TGMusicTrackFileUniqueId = @"fileUniqueId";
NSString *const TGMusicTrackAlbumCoverUniqueId = @"albumCoverUniqueId";

@interface TGMusicPlayer () <AVAudioPlayerDelegate>
@end

@interface TGMusicPlayer ()
+ (NSDictionary *)trackFromMessage:(NSDictionary *)message chatId:(int64_t)chatId;
- (void)seekToSeconds:(NSTimeInterval)seconds;
@end

@implementation TGMusicPlayer {
	TGMusicQueue *_queue;
	AVAudioPlayer *_player;
	NSTimer *_tick;
	BOOL _loading;
	BOOL _sessionActive;
	NSUInteger _token;
	NSTimeInterval _pendingOffset;
	NSTimeInterval _lastNowPlayingUpdate;
	NSString *_chatTitle;
	float _voiceRate;
	__weak id<TGExternalPlayback> _external;
	NSDictionary *_externalTrack;
	NSTimeInterval _externalTime;
	NSTimeInterval _externalDuration;
	BOOL _externalPlaying;
	NSInteger _externalIndex;
	NSInteger _externalCount;
	BOOL _playlistLoading;
	BOOL _endedAwaitingPlaylist;
	NSDictionary *_playerTrack;
	id _applicationBackgroundedObserverToken;
	id _applicationForegroundedObserverToken;
}

+ (instancetype)shared {
	static TGMusicPlayer *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ shared = [[TGMusicPlayer alloc] init]; });
	return shared;
}

+ (void)resetForAccountSwitch {
	TGMusicPlayer *player = [TGMusicPlayer shared];
	[player stop];
	[[TGMusicNowPlaying shared] resetArtwork];
}

- (instancetype)init {
	if (!(self = [super init]))
		return nil;
	_queue = [[TGMusicQueue alloc] init];
	_voiceRate = [TGPreferenceFlags voicePlaybackRate];
	__weak typeof(self) weakSelf = self;
	_applicationBackgroundedObserverToken = [TGApplicationDidEnterBackground observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf applicationBackgrounded];
	}];
	_applicationForegroundedObserverToken = [TGApplicationWillEnterForeground observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf applicationForegrounded];
	}];
	return self;
}

- (void)dealloc {
	if (_applicationBackgroundedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_applicationBackgroundedObserverToken];
	if (_applicationForegroundedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_applicationForegroundedObserverToken];
}

#pragma mark - tracks

+ (NSDictionary *)trackFromMessage:(NSDictionary *)message chatId:(int64_t)chatId {
	return [TGMusicPlaylistLoader trackFromMessage:message chatId:chatId];
}

#pragma mark - state

- (NSArray *)playlist {
	return _queue.tracks;
}

- (BOOL)shuffleEnabled {
	return _queue.shuffleEnabled;
}

- (TGMusicRepeatMode)repeatMode {
	return _queue.repeatMode;
}

- (BOOL)external {
	return _external != nil && _externalTrack != nil;
}

- (NSDictionary *)currentTrack {
	if (self.external)
		return _externalTrack;
	return _queue.currentTrack;
}

- (int64_t)currentMessageId {
	return [self.currentTrack[TGMusicTrackMessageId] longLongValue];
}

- (int64_t)currentChatId {
	return [self.currentTrack[TGMusicTrackChatId] longLongValue];
}

- (NSString *)chatTitle {
	return _chatTitle;
}

- (BOOL)voice {
	return [self.currentTrack[TGMusicTrackIsVoice] boolValue];
}

- (float)voiceRate {
	return _voiceRate;
}

- (BOOL)playing {
	if (self.external)
		return _externalPlaying;
	return _player != nil && _player.playing;
}

- (BOOL)loading {
	return _loading;
}

- (NSTimeInterval)currentTime {
	if (self.external)
		return _externalTime;
	return _player ? _player.currentTime : 0;
}

- (NSTimeInterval)duration {
	if (self.external) {
		if (_externalDuration > 0)
			return _externalDuration;
		return [_externalTrack[TGMusicTrackDuration] doubleValue];
	}
	if (_player && _player.duration > 0)
		return _player.duration;
	return [self.currentTrack[TGMusicTrackDuration] doubleValue];
}

- (CGFloat)playedFraction {
	NSTimeInterval total = self.duration;
	if (total <= 0)
		return 0;
	return (CGFloat)(self.currentTime / total);
}

- (BOOL)isCurrentMessage:(int64_t)messageId inChat:(int64_t)chatId {
	NSDictionary *track = self.currentTrack;
	if (!track)
		return NO;
	return [track[TGMusicTrackMessageId] longLongValue] == messageId &&
		[track[TGMusicTrackChatId] longLongValue] == chatId;
}

#pragma mark - starting

- (void)playMessage:(NSDictionary *)message
			 inChat:(int64_t)chatId
		  chatTitle:(NSString *)chatTitle
		fromSeconds:(NSTimeInterval)seconds {
	NSDictionary *track = [TGMusicPlayer trackFromMessage:message chatId:chatId];
	if (!track)
		return;
	int64_t messageId = [track[TGMusicTrackMessageId] longLongValue];

	if ([self isCurrentMessage:messageId inChat:chatId] && (_player || _loading)) {
		if (_loading && !_player && seconds <= 0) {
			[self stop];
			return;
		}
		if (seconds > 0) {
			[self seekToSeconds:seconds];
			if (!self.playing)
				[self toggle];
			return;
		}
		[self toggle];
		return;
	}

	_chatTitle = [chatTitle copy];
	[_queue setTracks:@[ [self named:track] ] index:0];
	[self startCurrentFromSeconds:seconds];
	[self loadPlaylistAround:track];
}

- (void)playVoiceMessageId:(int64_t)messageId
					chatId:(int64_t)chatId
					fileId:(long long)fileId
				  duration:(NSInteger)duration
					sender:(NSString *)sender
					  date:(int64_t)date {
	if (messageId == 0 || fileId <= 0)
		return;

	if ([self isCurrentMessage:messageId inChat:chatId] && (_player || _loading)) {
		if (_loading && !_player) {
			[self stop];
			return;
		}
		[self toggle];
		return;
	}

	NSMutableDictionary *track = [@{
		TGMusicTrackMessageId : @(messageId),
		TGMusicTrackChatId : @(chatId),
		TGMusicTrackFileId : @(fileId),
		TGMusicTrackTitle : TGStr_Message_Audio(),
		TGMusicTrackPerformer : @"",
		TGMusicTrackFileName : @"",
		TGMusicTrackDuration : @(duration),
		TGMusicTrackIsVoice : @YES,
		TGMusicTrackDate : @(date),
		TGMusicTrackAlbumCoverId : @0,
	} mutableCopy];
	if (sender)
		track[TGMusicTrackSender] = sender;

	_chatTitle = nil;
	[_queue setTracks:@[ [self named:track] ] index:0];
	[self startCurrentFromSeconds:0];
}

- (NSDictionary *)named:(NSDictionary *)track {
	return [TGMusicPlaylistLoader track:track namedInChat:_chatTitle];
}

- (void)loadPlaylistAround:(NSDictionary *)track {
	int64_t chatId = [track[TGMusicTrackChatId] longLongValue];
	int64_t messageId = [track[TGMusicTrackMessageId] longLongValue];
	BOOL voice = [track[TGMusicTrackIsVoice] boolValue];

	_playlistLoading = YES;
	__weak TGMusicPlayer *weakSelf = self;
	[TGMusicPlaylistLoader loadTracksAroundMessageId:messageId
											  inChat:chatId
											   voice:voice
										   chatTitle:_chatTitle
									   fallbackTrack:self.currentTrack
										  completion:^(NSArray *tracks, NSInteger index, TDError *error) {
											  TGMusicPlayer *strongSelf = weakSelf;
											  if (!strongSelf)
												  return;
											  strongSelf->_playlistLoading = NO;
											  if (error != nil) {
												  [strongSelf presentAlertWithMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
												  [strongSelf resumeAfterPlaylistArrived];
												  return;
											  }
											  if (![strongSelf isCurrentMessage:messageId inChat:chatId]) {
												  [strongSelf resumeAfterPlaylistArrived];
												  return;
											  }
											  if (!tracks.count)
												  return;
											  [strongSelf adoptPlaylist:tracks index:index];
											  [strongSelf resumeAfterPlaylistArrived];
										  }];
}

- (void)resumeAfterPlaylistArrived {
	if (!_endedAwaitingPlaylist)
		return;
	_endedAwaitingPlaylist = NO;
	NSInteger next = [_queue indexAfterCurrentWrapping:(_queue.repeatMode == TGMusicRepeatAll)];
	if (next == NSNotFound) {
		[self stop];
		return;
	}
	[_queue selectIndex:next];
	[self startCurrentFromSeconds:0];
}

- (void)adoptPlaylist:(NSArray *)tracks index:(NSInteger)index {
	[_queue setTracks:tracks index:index];
	[self postStateChanged];
}

- (void)startCurrentFromSeconds:(NSTimeInterval)seconds {
	NSDictionary *track = self.currentTrack;
	if (!track) {
		[self stop];
		return;
	}

	[self teardownPlayer];
	_playerTrack = track;
	_loading = YES;
	_pendingOffset = seconds;
	NSInteger token = ++_token;
	[TGMusicPlayerDidStart postObject:nil];
	[TGMusicPlayerBarRequested postObject:self];
	[self postStateChanged];

	long long fileId = [track[TGMusicTrackFileId] longLongValue];
	BOOL voice = [track[TGMusicTrackIsVoice] boolValue];
	NSString *fileName = track[TGMusicTrackFileName];

	__weak TGMusicPlayer *weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		TGMusicPlayer *strongSelf = weakSelf;
		if (!strongSelf || token != strongSelf->_token)
			return;
		if (!path.length) {
			[strongSelf failedWithMessage:TGStr_Music_DownloadFailed()];
			return;
		}
		[TGMusicDecoder openPlayerAtPath:path fileName:fileName voice:voice completion:^(AVAudioPlayer *ready) {
			TGMusicPlayer *innerSelf = weakSelf;
			if (!innerSelf || token != innerSelf->_token)
				return;
			if (!ready) {
				[innerSelf failedWithMessage:TGStr_Music_PlaybackFailed()];
				return;
			}
			[innerSelf beginPlaybackWith:ready];
		}];
	}];
}

- (void)beginPlaybackWith:(AVAudioPlayer *)player {
	_loading = NO;
	_player = player;
	_player.delegate = self;
	if (self.voice) {
		_player.enableRate = YES;
		[_player prepareToPlay];
	}
	[self activateSession];
	if (_pendingOffset > 0) {
		_player.currentTime = MIN(_pendingOffset, _player.duration);
		_pendingOffset = 0;
	}
	[_player play];
	[self applyVoiceRate];
	[self startTick];
	[self updateNowPlaying];
	[self postStateChanged];
}

- (void)failedWithMessage:(NSString *)message {
	_loading = NO;
	[self stop];
	[self presentAlertWithMessage:message];
}

- (void)presentAlertWithMessage:(NSString *)message {
	[TGMusicPlayerPresentAlert postObject:nil message:message];
}

#pragma mark - transport

- (void)toggle {
	if (self.external) {
		[_external externalPlaybackToggle];
		return;
	}
	if (_loading)
		return;
	if (!_player) {
		if (self.currentTrack)
			[self startCurrentFromSeconds:0];
		return;
	}
	if (_player.playing) {
		[_player pause];
		[self stopTick];
	} else {
		[self activateSession];
		[_player play];
		[self applyVoiceRate];
		[self startTick];
	}
	[self updateNowPlaying];
	[self postStateChanged];
}

- (NSInteger)currentIndex {
	return self.external ? _externalIndex : _queue.index;
}

- (void)playNext {
	if (self.external) {
		[_external externalPlaybackNext];
		return;
	}
	NSInteger next = [_queue indexAfterCurrentWrapping:YES];
	if (next == NSNotFound)
		return;
	[_queue selectIndex:next];
	[self startCurrentFromSeconds:0];
}

- (void)playPrevious {
	if (self.external) {
		if (_externalTime > 3.0) {
			[_external externalPlaybackSeekToSeconds:0];
			return;
		}
		[_external externalPlaybackPrevious];
		return;
	}
	if (!_queue.hasPrevious)
		return;
	if (_player && _player.currentTime > 3.0) {
		[self seekToSeconds:0];
		return;
	}
	if (_queue.index == 0) {
		[self seekToSeconds:0];
		return;
	}
	[_queue selectIndex:_queue.index - 1];
	[self startCurrentFromSeconds:0];
}

- (void)playTrackAtIndex:(NSInteger)index {
	if (self.external)
		return;
	if (index < 0 || index >= (NSInteger)_queue.tracks.count)
		return;
	if (index == _queue.index && _player) {
		[self toggle];
		return;
	}
	[_queue selectIndex:index];
	[self startCurrentFromSeconds:0];
}

- (void)seekToFraction:(CGFloat)fraction {
	NSTimeInterval total = self.duration;
	if (total <= 0)
		return;
	[self seekToSeconds:total * MAX((CGFloat)0, MIN((CGFloat)1, fraction))];
}

- (void)seekToSeconds:(NSTimeInterval)seconds {
	if (self.external) {
		[_external externalPlaybackSeekToSeconds:MAX((NSTimeInterval)0, seconds)];
		return;
	}
	if (!_player) {
		_pendingOffset = seconds;
		return;
	}
	_player.currentTime = MAX((NSTimeInterval)0, MIN(seconds, _player.duration));
	[self updateNowPlaying];
	[self postProgress];
}

- (void)applyVoiceRate {
	if (!_player || !self.voice)
		return;
	_player.enableRate = YES;
	_player.rate = _voiceRate;
}

- (void)cycleVoiceRate {
	if (!self.voice)
		return;
	if (_voiceRate < 1.25f)
		_voiceRate = 1.5f;
	else if (_voiceRate < 1.75f)
		_voiceRate = 2.0f;
	else
		_voiceRate = 1.0f;
	[TGPreferenceFlags setVoicePlaybackRate:_voiceRate];
	if (self.external)
		[_external externalPlaybackSetRate:_voiceRate];
	else
		[self applyVoiceRate];
	[self postStateChanged];
}

#pragma mark - external playback

- (void)attachExternalTrack:(NSDictionary *)track
				   delegate:(id<TGExternalPlayback>)delegate {
	if (!track || !delegate)
		return;

	id<TGExternalPlayback> previous = _external;
	_external = nil;
	_externalTrack = nil;
	if (previous && previous != delegate)
		[previous externalPlaybackStop];
	[self teardownPlayer];
	[_queue clear];
	_loading = NO;
	_token++;

	_external = delegate;
	_externalTrack = [track copy];
	_externalTime = 0;
	_externalDuration = [track[TGMusicTrackDuration] doubleValue];
	_externalPlaying = YES;
	_externalIndex = 0;
	_externalCount = 1;

	[TGMusicPlayerDidStart postObject:nil];
	[TGMusicPlayerBarRequested postObject:self];
	[self clearNowPlaying];
	[self postStateChanged];
}

- (void)externalDidUpdateTime:(NSTimeInterval)time
					 duration:(NSTimeInterval)duration
					  playing:(BOOL)playing {
	if (!self.external)
		return;
	BOOL wasPlaying = _externalPlaying;
	_externalTime = MAX((NSTimeInterval)0, time);
	if (duration > 0)
		_externalDuration = duration;
	_externalPlaying = playing;
	[self postProgress];
	if (wasPlaying != playing)
		[self postStateChanged];
}

- (void)externalDidUpdatePosition:(NSInteger)index count:(NSInteger)count {
	if (!self.external)
		return;
	_externalIndex = index;
	_externalCount = count;
	[self postStateChanged];
}

- (void)detachExternal:(id<TGExternalPlayback>)delegate {
	if (!self.external)
		return;
	if (delegate && delegate != _external)
		return;
	_external = nil;
	_externalTrack = nil;
	_externalTime = 0;
	_externalDuration = 0;
	_externalPlaying = NO;
	_externalIndex = 0;
	_externalCount = 0;
	[self deactivateSession];
	[self postStateChanged];
}

- (void)chatClosed:(int64_t)chatId {
	NSDictionary *track = self.currentTrack;
	if (!track || ![track[TGMusicTrackIsVoice] boolValue])
		return;
	if ([track[TGMusicTrackChatId] longLongValue] != chatId)
		return;
	[self stop];
}

- (void)chatOpened:(int64_t)chatId {
	NSDictionary *track = self.currentTrack;
	if (!track || ![track[TGMusicTrackIsVoice] boolValue])
		return;
	if ([track[TGMusicTrackChatId] longLongValue] == chatId)
		return;
	[self stop];
}

- (BOOL)hasNext {
	if (self.external)
		return _externalIndex + 1 < _externalCount;
	return _queue.hasNext;
}

- (BOOL)hasPrevious {
	if (self.external)
		return YES;
	return _queue.hasPrevious;
}

- (void)stop {
	if (self.external) {
		[_external externalPlaybackStop];
		[self detachExternal:nil];
		return;
	}
	[self teardownPlayer];
	[_queue clear];
	_loading = NO;
	_endedAwaitingPlaylist = NO;
	_token++;
	[self clearNowPlaying];
	[self deactivateSession];
	[self postStateChanged];
}

- (void)teardownPlayer {
	[self reportListenedForPlayerTrack];
	if (_loading && !_player) {
		long long pendingFileId = [_playerTrack[TGMusicTrackFileId] longLongValue];
		if (pendingFileId > 0)
			[TGFileDownloadService cancelDownloadOfFile:pendingFileId onlyIfPending:NO];
	}
	[self stopTick];
	_player.delegate = nil;
	[_player stop];
	_player = nil;
	_playerTrack = nil;
}

- (void)reportListenedForPlayerTrack {
	if (!_player || !_playerTrack)
		return;
	long long fileId = [_playerTrack[TGMusicTrackFileId] longLongValue];
	NSInteger listened = (NSInteger)llround(_player.currentTime);
	if (fileId <= 0 || listened <= 0)
		return;
	[TGFileDownloadService reportAudioListened:fileId durationSeconds:listened];
}

#pragma mark - AVAudioPlayerDelegate

- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag {
	if (player != _player)
		return;
	if (_queue.repeatMode == TGMusicRepeatOne) {
		[self startCurrentFromSeconds:0];
		return;
	}
	NSInteger next = [_queue indexAfterCurrentWrapping:(_queue.repeatMode == TGMusicRepeatAll)];
	if (next != NSNotFound) {
		[_queue selectIndex:next];
		[self startCurrentFromSeconds:0];
		return;
	}
	if (_playlistLoading) {
		_endedAwaitingPlaylist = YES;
		[self stopTick];
		[self postStateChanged];
		return;
	}
	[self stop];
}

- (void)audioPlayerDecodeErrorDidOccur:(AVAudioPlayer *)player error:(NSError *)error {
	if (player == _player)
		[self stop];
}

- (void)audioPlayerBeginInterruption:(AVAudioPlayer *)player {
	[self stopTick];
	[self postStateChanged];
}

- (void)audioPlayerEndInterruption:(AVAudioPlayer *)player withOptions:(NSUInteger)flags {
	if (player != _player)
		return;
	[self activateSession];
	if (flags & AVAudioSessionInterruptionOptionShouldResume) {
		[_player play];
		[self applyVoiceRate];
		[self startTick];
	}
	[self postStateChanged];
}

#pragma mark - session, remote control, lock screen

- (void)activateSession {
	[[TGAudioSession shared] setMode:TGAudioSessionModePlayback forUser:self];
	if (!_sessionActive) {
		_sessionActive = YES;
		[TGMusicRemoteControl setReceiving:YES];
	}
}

- (void)deactivateSession {
	if (!_sessionActive)
		return;
	_sessionActive = NO;
	[TGMusicRemoteControl setReceiving:NO];
	[[TGAudioSession shared] setMode:TGAudioSessionModeInactive forUser:self];
}

- (void)handleRemoteControlEvent:(UIEvent *)event {
	switch ([TGMusicRemoteControl commandForEvent:event]) {
		case TGMusicRemoteCommandToggle:
			[self toggle];
			break;
		case TGMusicRemoteCommandNext:
			if (!self.voice)
				[self playNext];
			break;
		case TGMusicRemoteCommandPrevious:
			if (!self.voice)
				[self playPrevious];
			break;
		case TGMusicRemoteCommandStop:
			[self stop];
			break;
		default:
			break;
	}
}

- (void)setShuffleEnabled:(BOOL)shuffleEnabled {
	if (_queue.shuffleEnabled == shuffleEnabled)
		return;
	_queue.shuffleEnabled = shuffleEnabled;
	[self postStateChanged];
}

- (void)setRepeatMode:(TGMusicRepeatMode)repeatMode {
	if (_queue.repeatMode == repeatMode)
		return;
	_queue.repeatMode = repeatMode;
	[self postStateChanged];
}

- (UIImage *)currentArtwork {
	return [[TGMusicNowPlaying shared] artworkForTrack:self.currentTrack didLoad:[self artworkDidLoadBlock]];
}

- (void (^)(void))artworkDidLoadBlock {
	__weak TGMusicPlayer *weakSelf = self;
	return ^{
		TGMusicPlayer *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf updateNowPlaying];
		[strongSelf postStateChanged];
	};
}

- (void)updateNowPlaying {
	[[TGMusicNowPlaying shared] updateWithTrack:self.currentTrack
									   duration:self.duration
									currentTime:self.currentTime
										playing:self.playing
								 didLoadArtwork:[self artworkDidLoadBlock]];
	_lastNowPlayingUpdate = [NSDate timeIntervalSinceReferenceDate];
}

- (void)clearNowPlaying {
	[[TGMusicNowPlaying shared] clear];
}

#pragma mark - ticking

- (void)startTick {
	[self stopTick];
	_tick = [NSTimer scheduledTimerWithTimeInterval:0.2
											 target:self
										   selector:@selector(ticked)
										   userInfo:nil
											repeats:YES];
}

- (void)stopTick {
	[_tick invalidate];
	_tick = nil;
}

- (void)ticked {
	[self postProgress];
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - _lastNowPlayingUpdate > 2.0)
		[self updateNowPlaying];
}

- (void)applicationBackgrounded {
	[self stopTick];
}

- (void)applicationForegrounded {
	if (self.playing)
		[self startTick];
}

#pragma mark - notifications

- (void)postStateChanged {
	[TGMusicPlayerStateChanged postObject:self];
}

- (void)postProgress {
	[TGMusicPlayerProgress postObject:self];
}

@end

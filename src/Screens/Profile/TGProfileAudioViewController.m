#import "TGDurationText.h"
#import "TGProfileAudioViewController.h"
#import "TGProfileAudioScreen.h"
#import "TGProfileAudioPickerScreen.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Search.h"
#import "TGFileDownloadService.h"
#import "TGAccountInfoService.h"
#import "TGMessageService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Account.h"
#import "TGClient+TDSenders.h"
#import "TGAccountDerivation.h"
#import "TDLib.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"
#import "TGSettingsService.h"

static NSString *TGProfileAudioDuration(NSInteger seconds) {
	return TGDurationText(seconds);
}

static TDAudio *TGProfileAudioOfMessage(TDMessage *message) {
	return [message.content isKindOfClass:TDMessageAudio.class] ? ((TDMessageAudio *)message.content).audio : nil;
}

static NSString *TGProfileAudioTitle(TDAudio *audio) {
	return audio.title.length ? audio.title : audio.fileName.length ? audio.fileName : TGStr_Attachment_Audio();
}

static NSString *TGProfileAudioSubtitle(TDAudio *audio) {
	NSString *performer = audio.performer.length ? audio.performer : nil;
	NSInteger duration = audio.duration;
	return performer.length
		? [NSString stringWithFormat:@"%@ · %@", performer, TGProfileAudioDuration(duration)]
		: TGProfileAudioDuration(duration);
}

@interface TGProfileAudioPickerViewController : TGTableScreenController
@property (nonatomic, copy) void (^onPicked)(TDMessage *message);
@end

@interface TGProfileAudioPickerViewController () <TGProfileAudioPickerScreenSource>
@property (nonatomic, strong) NSMutableArray<TDMessage *> *candidates;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL downloading;
@property (nonatomic, assign) NSInteger downloadingIndex;
@end

@implementation TGProfileAudioPickerViewController

- (instancetype)init {
	__block __weak TGProfileAudioPickerViewController *source = nil;
	self = [super initWithBuilder:^{ return TGProfileAudioPickerScreenBuild(source); } style:TGProfileAudioPickerScreenStyle()];
	if (self) {
		source = self;
		_candidates = [NSMutableArray array];
		_downloadingIndex = -1;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	__weak typeof(self) weakSelf = self;
	[TGMessageService sharedMessagesInChat:savedId
									topicId:0
									  query:@""
								 filterName:@"searchMessagesFilterAudio"
							  fromMessageId:0
									  limit:50
								 completion:^(NSArray<TDMessage *> *messages, int64_t nextFromMessageId, TDError *error) {
									 (void)nextFromMessageId;
									 __strong typeof(weakSelf) strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 strongSelf.loaded = YES;
									 strongSelf.loadFailed = error != nil || messages == nil;
									 if (!strongSelf.loadFailed)
									 	[strongSelf.candidates addObjectsFromArray:messages];
									 [strongSelf refreshScreen];
								 }];
}

- (TDAudio *)audioAt:(NSInteger)row {
	return TGProfileAudioOfMessage(self.candidates[(NSUInteger)row]);
}

- (NSString *)pickerFooter {
	if (self.loadFailed)
		return TGStr_Settings_ProfileMusicLoadFailed();
	if (self.loaded && self.candidates.count == 0)
		return TGStr_Settings_ProfileMusicNoneSaved();
	return nil;
}

- (NSArray *)audioRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.candidates.count; index++) {
		TDAudio *audio = [self audioAt:index];
		NSString *identifier = [NSString stringWithFormat:@"audio_%ld", (long)index];
		NSString *subtitle = (self.downloading && index == self.downloadingIndex)
			? TGStr_DownloadList_DownloadingHeader()
			: TGProfileAudioSubtitle(audio);
		__weak typeof(self) weakSelf = self;
		[rows addObject:[TGTableRow subtitleRowWithIdentifier:identifier title:TGProfileAudioTitle(audio) subtitle:subtitle action:^{
			TGProfileAudioPickerViewController *strongSelf = weakSelf;
			[strongSelf pickAudioAtIndex:index];
		}]];
	}
	return rows;
}

- (void)pickAudioAtIndex:(NSInteger)index {
	if (self.downloading)
		return;

	TDMessage *message = self.candidates[(NSUInteger)index];
	long long fileId = [self audioAt:index].audio.identifier;
	if (fileId <= 0)
		return;

	self.downloading = YES;
	self.downloadingIndex = index;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.downloading = NO;
		strongSelf.downloadingIndex = -1;
		if (!path.length) {
			[TGSnackbar showInView:strongSelf.view text:TGStr_Media_CouldNotStartDownload() seconds:2 onCommit:nil];
			[strongSelf refreshScreen];
			return;
		}
		if (strongSelf.onPicked)
			strongSelf.onPicked(message);
	}];
}

@end

@interface TGProfileAudioViewController () <TGProfileAudioScreenSource>
@property (nonatomic, strong) NSMutableArray<TDAudio *> *audios;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL adding;
@end

@implementation TGProfileAudioViewController

- (instancetype)init {
	__block __weak TGProfileAudioViewController *source = nil;
	self = [super initWithBuilder:^{ return TGProfileAudioScreenBuild(source); } style:TGProfileAudioScreenStyle()];
	if (self) {
		source = self;
		_audios = [NSMutableArray array];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService profileAudiosForCurrentUserWithOffset:0 limit:20 completion:^(TDAudios *audios, TDError *error) {
		__strong typeof(weakSelf) innerSelf = weakSelf;
		if (!innerSelf)
			return;
		innerSelf.loaded = YES;
		innerSelf.loadFailed = error != nil || audios.audios == nil;
		if (!innerSelf.loadFailed)
			innerSelf.audios = [NSMutableArray arrayWithArray:audios.audios];
		[innerSelf refreshScreen];
	}];
}

- (void)addTapped {
	TGProfileAudioPickerViewController *picker = [[TGProfileAudioPickerViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(TDMessage *message) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf addFromMessage:message];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)addFromMessage:(TDMessage *)message {
	if (self.adding)
		return;

	TDAudio *audio = TGProfileAudioOfMessage(message);
	long long fileId = audio.audio.identifier;
	if (fileId <= 0)
		return;

	self.adding = YES;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!path.length) {
			strongSelf.adding = NO;
			[TGSnackbar showInView:strongSelf.view text:TGStr_Media_CouldNotStartDownload() seconds:2 onCommit:nil];
			return;
		}
		NSString *title = TGProfileAudioTitle(audio);
		NSString *performer = audio.performer.length ? audio.performer : nil;
		NSInteger duration = audio.duration;
		void (^added)(TDError *) = ^(TDError *error) {
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			innerSelf.adding = NO;
			if (!error) {
				[innerSelf.navigationController popToViewController:innerSelf animated:YES];
				[innerSelf reload];
			}
		};
		[TGAccountInfoService addProfileAudioAtPath:path title:title performer:performer duration:duration completion:added];
	}];
}

- (NSString *)songsFooter {
	if (self.loadFailed)
		return TGStr_Settings_ProfileMusicLoadFailed();
	if (self.loaded && self.audios.count == 0)
		return TGStr_Settings_ProfileMusicEmpty();
	return TGStr_Settings_ProfileMusicFooter();
}

- (NSArray *)songRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (TDAudio *song in self.audios) {
		NSString *identifier = [NSString stringWithFormat:@"song_%ld", (long)index];
		index++;
		[rows addObject:[TGTableRow subtitleRowWithIdentifier:identifier title:TGProfileAudioTitle(song) subtitle:TGProfileAudioSubtitle(song) action:nil]];
	}
	return rows;
}

- (void)removeSongAt:(NSInteger)index {
	TDAudio *song = self.audios[(NSUInteger)index];
	long long fileId = song.audio.identifier;
	[self.audios removeObjectAtIndex:(NSUInteger)index];
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService removeProfileAudioWithFileId:(int32_t)fileId completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Profile_SongCouldNotBeRemoved()
					   seconds:2
					  onCommit:nil];
		[strongSelf reload];
	}];
}

- (void)moveSongFrom:(NSInteger)from to:(NSInteger)to {
	TDAudio *song = self.audios[(NSUInteger)from];
	[self.audios removeObjectAtIndex:(NSUInteger)from];
	[self.audios insertObject:song atIndex:(NSUInteger)to];

	long long movedFileId = song.audio.identifier;
	long long afterFileId = to > 0
		? self.audios[(NSUInteger)to - 1].audio.identifier
		: 0;
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService setProfileAudioPositionWithFileId:(int32_t)movedFileId afterFileId:(int32_t)afterFileId completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Profile_SongsCouldNotBeReordered()
					   seconds:2
					  onCommit:nil];
		[strongSelf reload];
	}];
}

@end

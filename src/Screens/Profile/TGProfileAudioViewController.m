#import "TGProfileAudioViewController.h"
#import "TGProfileAudioListBridge.h"
#import "TGProfileAudioModels.h"
#import "TGProfileAudioFields.h"
#import "TGProfileAudioPickerController.h"
#import "TGProfileAudioPickerListBridge.h"
#import "TGProfileAudioPickerModels.h"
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
#import "TGAlertView.h"
#import "TGSettingsService.h"

static TDAudio *TGProfileAudioOfMessage(TDMessage *message) {
	return [message.content isKindOfClass:TDMessageAudio.class] ? ((TDMessageAudio *)message.content).audio : nil;
}

@interface TGProfileAudioPickerViewController : TGProfileAudioPickerController
@property (nonatomic, copy) void (^onPicked)(TDMessage *message);
@end

@interface TGProfileAudioPickerViewController () <TGProfileAudioPickerListHandler>
@property (nonatomic, strong) TGProfileAudioPickerListBridge *list;
@property (nonatomic, strong) NSMutableArray<TDMessage *> *candidates;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL downloading;
@property (nonatomic, assign) NSInteger downloadingIndex;
@end

@implementation TGProfileAudioPickerViewController

- (instancetype)init {
	TGProfileAudioPickerListBridge *list = [[TGProfileAudioPickerListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_candidates = [NSMutableArray array];
		_downloadingIndex = -1;
	}
	return self;
}

- (NSArray *)pickerModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.candidates.count];
	for (NSInteger index = 0; index < (NSInteger)self.candidates.count; index++) {
		TDMessage *message = self.candidates[(NSUInteger)index];
		[models addObject:@{
			@"title": TGProfileAudioTitle([self audioAt:index]),
			@"subtitle": TGProfileAudioSubtitle([self audioAt:index]),
			@"downloading": @(self.downloading && index == self.downloadingIndex),
			@"index": @(index),
			@"message": message,
		}];
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGProfileAudioPickerModels *container, NSError *error))completion {
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	__weak typeof(self) weakSelf = self;
	[TGMessageService sharedMessagesInChat:savedId
									topicId:0
									  query:@""
									filter:[[TDSearchMessagesFilterAudio alloc] init]
							  fromMessageId:0
									  limit:50
								 completion:^(NSArray<TDMessage *> *messages, int64_t nextFromMessageId, TDError *error) {
									 (void)nextFromMessageId;
									 __strong typeof(weakSelf) strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 strongSelf.loaded = YES;
									 strongSelf.loadFailed = error != nil || messages == nil;
									 if (strongSelf.loadFailed) {
									 	completion(nil, [NSError errorWithDomain:@"TGProfileAudioPicker" code:error.code userInfo:nil]);
									 	return;
									 }
									 [strongSelf.candidates addObjectsFromArray:messages];
									 TGProfileAudioPickerModels *container = [[TGProfileAudioPickerModels alloc] init];
									 container.models = [strongSelf pickerModels];
									 completion(container, nil);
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

- (void)selectModel:(NSDictionary *)model {
	if (self.downloading)
		return;

	NSInteger index = [model[@"index"] integerValue];
	if (index < 0 || (NSUInteger)index >= self.candidates.count)
		return;
	TDMessage *message = model[@"message"];
	long long fileId = [self audioAt:index].audio.identifier;
	if (fileId <= 0)
		return;

	self.downloading = YES;
	self.downloadingIndex = index;
	self.list.models = [self pickerModels];

	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.downloading = NO;
		strongSelf.downloadingIndex = -1;
		if (!path.length) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotStartDownload() message:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
			strongSelf.list.models = [strongSelf pickerModels];
			[strongSelf refreshScreen];
			return;
		}
		if (strongSelf.onPicked)
			strongSelf.onPicked(message);
	}];
}

@end

@interface TGProfileAudioViewController () <TGProfileAudioListHandler>
@property (nonatomic, strong) NSMutableArray<TDAudio *> *audios;
@property (nonatomic, strong) TGProfileAudioListBridge *list;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL adding;
@end

@implementation TGProfileAudioViewController

- (instancetype)init {
	TGProfileAudioListBridge *list = [[TGProfileAudioListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_audios = [NSMutableArray array];
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGProfileAudioModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService profileAudiosForCurrentUserWithOffset:0 limit:20 completion:^(TDAudios *audios, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf) {
			completion(nil, [NSError errorWithDomain:@"TGProfileAudio" code:1 userInfo:nil]);
			return;
		}
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil || audios.audios == nil;
		if (strongSelf.loadFailed) {
			completion(nil, [NSError errorWithDomain:@"TGProfileAudio" code:error.code userInfo:nil]);
			return;
		}
		strongSelf.audios = [NSMutableArray arrayWithArray:audios.audios];
		TGProfileAudioModels *container = [[TGProfileAudioModels alloc] init];
		container.models = [NSArray arrayWithArray:strongSelf.audios];
		completion(container, nil);
	}];
}

- (void)reloadAudios {
	__weak typeof(self) weakSelf = self;
	[self.bridge loadWithCompletion:^(__unused NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf refreshScreen];
	}];
}

- (NSString *)songsFooter {
	if (self.loadFailed)
		return TGStr_Settings_ProfileMusicLoadFailed();
	if (self.loaded && self.audios.count == 0)
		return TGStr_Settings_ProfileMusicEmpty();
	return TGStr_Settings_ProfileMusicFooter();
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
			[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotStartDownload() message:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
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
				[innerSelf reloadAudios];
			}
		};
		[TGAccountInfoService addProfileAudioAtPath:path title:title performer:performer duration:duration completion:added];
	}];
}

- (void)removeSongAt:(NSInteger)index {
	TDAudio *song = self.audios[(NSUInteger)index];
	long long fileId = song.audio.identifier;
	[self.audios removeObjectAtIndex:(NSUInteger)index];
	self.list.models = [NSArray arrayWithArray:self.audios];
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService removeProfileAudioWithFileId:(int32_t)fileId completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotRemoveSong() message:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
		[strongSelf reloadAudios];
	}];
}

- (void)moveSongFrom:(NSInteger)from to:(NSInteger)to {
	TDAudio *song = self.audios[(NSUInteger)from];
	[self.audios removeObjectAtIndex:(NSUInteger)from];
	[self.audios insertObject:song atIndex:(NSUInteger)to];
	self.list.models = [NSArray arrayWithArray:self.audios];

	long long movedFileId = song.audio.identifier;
	long long afterFileId = to > 0
		? self.audios[(NSUInteger)to - 1].audio.identifier
		: 0;
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService setProfileAudioPositionWithFileId:(int32_t)movedFileId afterFileId:(int32_t)afterFileId completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotReorderSongs() message:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
		[strongSelf reloadAudios];
	}];
}

@end

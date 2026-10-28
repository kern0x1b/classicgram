#import "TGDurationText.h"
#import "TGProfileAudioViewController.h"
#import "TGProfileAudioScreen.h"
#import "TGProfileAudioPickerScreen.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Search.h"
#import "TGClient+Files.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Account.h"
#import "TGFlattenAccount.h"
#import "TDError.h"
#import "TDUser.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"

static NSString *TGProfileAudioDuration(NSInteger seconds) {
	return TGDurationText(seconds);
}

static NSString *TGProfileAudioTitle(NSDictionary *audio) {
	return [audio[@"title"] isKindOfClass:[NSString class]] && [audio[@"title"] length]
		? audio[@"title"]
		: [audio[@"file_name"] isKindOfClass:[NSString class]]
		? audio[@"file_name"]
		: @"Audio";
}

static NSString *TGProfileAudioSubtitle(NSDictionary *audio) {
	NSString *performer = [audio[@"performer"] isKindOfClass:[NSString class]]
		? audio[@"performer"]
		: @"";
	NSInteger duration = [audio[@"duration"] integerValue];
	return performer.length
		? [NSString stringWithFormat:@"%@ · %@", performer, TGProfileAudioDuration(duration)]
		: TGProfileAudioDuration(duration);
}

@interface TGProfileAudioPickerViewController : TGTableScreenController
@property (nonatomic, copy) void (^onPicked)(NSDictionary *message);
@end

@interface TGProfileAudioPickerViewController () <TGProfileAudioPickerScreenSource>
@property (nonatomic, strong) NSMutableArray *candidates;
@property (nonatomic, assign) BOOL loaded;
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
	int64_t savedId = [[TGClient shared] savedMessagesChatId];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] sharedMediaInChat:savedId
								 topicId:0
								   query:@""
							  filterName:@"searchMessagesFilterAudio"
						   fromMessageId:0
								   limit:50
							  completion:^(NSDictionary *result, int64_t nextFromMessageId) {
								  (void)nextFromMessageId;
								  __strong typeof(weakSelf) strongSelf = weakSelf;
								  if (!strongSelf)
									  return;
								  strongSelf.loaded = YES;
								  NSArray *messages = [result[@"messages"] isKindOfClass:[NSArray class]]
									  ? result[@"messages"]
									  : @[];
								  [strongSelf.candidates addObjectsFromArray:messages];
								  [strongSelf refreshScreen];
							  }];
}

- (NSDictionary *)audioContentAt:(NSInteger)row {
	NSDictionary *message = self.candidates[(NSUInteger)row];
	NSDictionary *content = [message[@"content"] isKindOfClass:[NSDictionary class]]
		? message[@"content"]
		: nil;
	return [content[@"audio"] isKindOfClass:[NSDictionary class]] ? content[@"audio"] : nil;
}

- (NSString *)pickerFooter {
	if (self.loaded && self.candidates.count == 0)
		return TGStr_Settings_ProfileMusicNoneSaved();
	return nil;
}

- (NSArray *)audioRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.candidates.count; index++) {
		NSDictionary *audio = [self audioContentAt:index];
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

	NSDictionary *message = self.candidates[(NSUInteger)index];
	NSDictionary *content = message[@"content"];
	NSDictionary *audio = content[@"audio"];
	NSDictionary *file = [audio[@"audio"] isKindOfClass:[NSDictionary class]] ? audio[@"audio"] : nil;
	long long fileId = [file[@"id"] longLongValue];
	if (fileId <= 0)
		return;

	self.downloading = YES;
	self.downloadingIndex = index;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] downloadFile:fileId completion:^(NSString *path) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.downloading = NO;
		strongSelf.downloadingIndex = -1;
		if (!path.length) {
			[strongSelf refreshScreen];
			return;
		}
		if (strongSelf.onPicked)
			strongSelf.onPicked(message);
	}];
}

@end

@interface TGProfileAudioViewController () <TGProfileAudioScreenSource>
@property (nonatomic, strong) NSMutableArray *audios;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) int64_t myUserId;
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
	self.navigationItem.leftBarButtonItem = self.editButtonItem;
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] accountInfoWithCompletion:^(TDUser *user, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.myUserId = user.identifier;
		if (!strongSelf.myUserId) {
			strongSelf.loaded = YES;
			[strongSelf refreshScreen];
			return;
		}
		[[TGClient shared] profileAudiosForUser:strongSelf.myUserId offset:0 limit:20
									 completion:^(TDAudios *audios, TDError *error) {
										 __strong typeof(weakSelf) innerSelf = weakSelf;
										 if (!innerSelf)
											 return;
										 innerSelf.loaded = YES;
										 innerSelf.loadFailed = error != nil;
										 if (!error)
											 innerSelf.audios = [TGAccountProfileAudioRows(audios) mutableCopy] ?: [NSMutableArray array];
										 [innerSelf refreshScreen];
									 }];
	}];
}

- (void)addTapped {
	TGProfileAudioPickerViewController *picker = [[TGProfileAudioPickerViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(NSDictionary *message) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf addFromMessage:message];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)addFromMessage:(NSDictionary *)message {
	if (self.adding)
		return;

	NSDictionary *audio = message[@"content"][@"audio"];
	NSDictionary *file = audio[@"audio"];
	long long fileId = [file[@"id"] longLongValue];
	if (fileId <= 0)
		return;

	self.adding = YES;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] downloadFile:fileId completion:^(NSString *path) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!path.length) {
			strongSelf.adding = NO;
			return;
		}
		NSString *title = [audio[@"title"] isKindOfClass:[NSString class]] ? audio[@"title"] : @"";
		NSString *performer = [audio[@"performer"] isKindOfClass:[NSString class]]
			? audio[@"performer"]
			: @"";
		NSInteger duration = [audio[@"duration"] integerValue];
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
		TGClient *client = [TGClient shared];
		[client addProfileAudioAtPath:path title:title performer:performer duration:duration completion:added];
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
	for (NSDictionary *song in self.audios) {
		NSString *identifier = [NSString stringWithFormat:@"song_%ld", (long)index];
		index++;
		[rows addObject:[TGTableRow subtitleRowWithIdentifier:identifier title:TGProfileAudioTitle(song) subtitle:TGProfileAudioSubtitle(song) action:nil]];
	}
	return rows;
}

- (void)removeSongAt:(NSInteger)index {
	NSDictionary *song = self.audios[(NSUInteger)index];
	long long fileId = [song[@"fileId"] longLongValue];
	[self.audios removeObjectAtIndex:(NSUInteger)index];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] removeProfileAudioFileId:fileId completion:^(TDError *error) {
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
	NSDictionary *song = self.audios[(NSUInteger)from];
	[self.audios removeObjectAtIndex:(NSUInteger)from];
	[self.audios insertObject:song atIndex:(NSUInteger)to];

	long long movedFileId = [song[@"fileId"] longLongValue];
	long long afterFileId = to > 0
		? [self.audios[(NSUInteger)to - 1][@"fileId"] longLongValue]
		: 0;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setProfileAudioFileId:movedFileId
								 afterFileId:afterFileId
								  completion:^(TDError *error) {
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

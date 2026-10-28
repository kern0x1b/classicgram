#import "TGGroupCallViewController.h"

#import "TGGroupCallScreen.h"
#import "TGCallService.h"
#import "TGGroupCallInfo.h"
#import "TGClient.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"
#import "TGTableRow.h"

static NSString *TGGroupCallParticipantCountText(NSInteger participantCount) {
	return TGStr_VoiceChat_ParticipantsCount(participantCount);
}

@interface TGGroupCallViewController () <TGGroupCallScreenSource>

@property (nonatomic, strong) TGGroupCallInfo *callInfo;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, strong) id groupCallObserverToken;

@end

@implementation TGGroupCallViewController

- (instancetype)initWithChatId:(int64_t)chatId
				   groupCallId:(int32_t)groupCallId
						 title:(NSString *)title {
	__block __weak TGGroupCallViewController *source = nil;
	self = [super initWithBuilder:^{ return TGGroupCallScreenBuild(source); } style:TGGroupCallScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	_groupCallId = groupCallId;
	_fallbackTitle = title.length ? title : TGStr_VoiceChat_Title();
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadCallInfo];

	__weak typeof(self) weakSelf = self;
	self.groupCallObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGGroupCallDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					TGGroupCallViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					if ([note.object intValue] != strongSelf.groupCallId)
						return;
					[strongSelf loadCallInfo];
				}];
}

- (void)dealloc {
	if (_groupCallObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_groupCallObserverToken];
}

- (void)loadCallInfo {
	__weak typeof(self) weakSelf = self;
	[TGCallService groupCallInfo:self.groupCallId completion:^(TGGroupCallInfo *info, TDError *error) {
		TGGroupCallViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.callInfo = info;
		[strongSelf refreshScreen];
	}];
}

- (NSArray *)recentSpeakers {
	if (!self.callInfo)
		return @[];
	return self.callInfo.recentSpeakers;
}

- (NSString *)callTitle {
	NSString *title = self.callInfo.title;
	return title.length ? title : self.fallbackTitle;
}

- (NSString *)callStatus {
	if (!self.loaded)
		return TGStr_Channel_NotificationLoading();
	if (self.loadFailed)
		return TGStr_Call_StatusFailed();
	if (![self callIsLive])
		return TGStr_Call_StatusEnded();
	return TGGroupCallParticipantCountText(self.callInfo.participantCount);
}

- (BOOL)callIsLive {
	if (!self.callInfo)
		return NO;
	return self.callInfo.isActive;
}

- (NSString *)speakersFooter {
	if (!self.loaded || self.loadFailed)
		return nil;
	if (![self recentSpeakers].count)
		return TGStr_VoiceChat_NoParticipantsFooter();
	return TGStr_VoiceChat_RecentSpeakersFooter();
}

- (NSArray *)speakerRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (TGGroupCallSpeaker *speaker in [self recentSpeakers]) {
		NSString *name = speaker.name.length ? speaker.name : TGStr_Contacts_UnknownName();
		NSString *initial = TGSafeFirstCharacter(name).uppercaseString;
		UIImage *image = [TGIcons avatarWithInitials:initial size:36
											colourId:speaker.senderId];
		NSString *subtitle = speaker.isSpeaking ? TGStr_VoiceChat_StatusSpeaking() : @"";
		TGTableRow *row = [TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"speaker.%lld", speaker.senderId]
			title:name
			subtitle:subtitle
			image:image
			action:nil];
		[rows addObject:row];
	}
	return rows;
}

@end

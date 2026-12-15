#import "TGGroupCallViewController.h"
#import "TGGroupCallListBridge.h"
#import "TGGroupCallInfo.h"
#import "TGCallService.h"
#import "TGNotificationCatalog.h"
#import "TDError.h"
#import "TGStrings.h"

static NSString *TGGroupCallParticipantCountText(NSInteger participantCount) {
	return TGStr_VoiceChat_ParticipantsCount(participantCount);
}

@interface TGGroupCallViewController () <TGGroupCallListHandler>

@property (nonatomic, strong) TGGroupCallListBridge *list;
@property (nonatomic, strong) TGGroupCallInfo *callInfo;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, strong) id groupCallObserverToken;
@property (nonatomic, copy) void (^pendingLoadCompletion)(TGGroupCallModels *container, NSError *error);

@end

@interface TGGroupCallViewController ()
@property (nonatomic, copy) NSString *fallbackTitle;
@end

@implementation TGGroupCallViewController

- (instancetype)initWithChatId:(int64_t)chatId
				   groupCallId:(int32_t)groupCallId
						 title:(NSString *)title {
	TGGroupCallListBridge *list = [[TGGroupCallListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_chatId = chatId;
		_groupCallId = groupCallId;
		_fallbackTitle = title.length ? title : TGStr_VoiceChat_Title();
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.groupCallObserverToken = [TGGroupCallDidChange observeOnMainQueue:^(TGGroupCallDidChangePayload *payload) {
		TGGroupCallViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.groupCallId != strongSelf.groupCallId)
			return;
		[strongSelf loadCallInfo];
	}];
}

- (void)dealloc {
	if (_groupCallObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_groupCallObserverToken];
}

#pragma mark - list bridge

- (void)loadModelsWithCompletion:(void (^)(TGGroupCallModels *container, NSError *error))completion {
	self.pendingLoadCompletion = completion;
	[self loadCallInfo];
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
		NSArray *models = info.recentSpeakers ?: @[];
		if (strongSelf.pendingLoadCompletion) {
			void (^completion)(TGGroupCallModels *, NSError *) = strongSelf.pendingLoadCompletion;
			strongSelf.pendingLoadCompletion = nil;
			TGGroupCallModels *container = [[TGGroupCallModels alloc] init];
			container.models = models;
			completion(container, nil);
			return;
		}
		strongSelf.list.models = models;
		[strongSelf refreshScreen];
	}];
}

#pragma mark - derived content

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

@end

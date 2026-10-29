#import "TGMessagePresentation.h"
#import "TGMessageModel.h"
#import "TDLib.h"
#import "TGStrings.h"
#import "TGFlattenMessage.h"

static TDChecklist *TGChecklistOf(TDMessageContent *content) {
	return [content isKindOfClass:TDMessageChecklist.class] ? ((TDMessageChecklist *)content).list : nil;
}

static int64_t TGPresentationSenderId(TDMessageSender *sender) {
	if ([sender isKindOfClass:TDMessageSenderUser.class])
		return ((TDMessageSenderUser *)sender).userId;
	if ([sender isKindOfClass:TDMessageSenderChat.class])
		return ((TDMessageSenderChat *)sender).chatId;
	return 0;
}

static NSArray *TGChecklistTaskDictionaries(TDChecklist *list, TGFlattenContext *context) {
	NSMutableArray *tasks = [NSMutableArray arrayWithCapacity:list.tasks.count];
	for (TDChecklistTask *task in list.tasks) {
		BOOL done = task.completedBy != nil;
		[tasks addObject:@{
			@"id" : @(task.identifier),
			@"text" : task.text.text ?: @"",
			@"done" : @(done),
			@"completedByName" : done ? TGServiceUserName(context, TGPresentationSenderId(task.completedBy)) : @"",
		}];
	}
	return tasks;
}

static BOOL TGContentHasSpoiler(TDMessageContent *content) {
	if ([content isKindOfClass:TDMessagePhoto.class])
		return ((TDMessagePhoto *)content).hasSpoiler;
	if ([content isKindOfClass:TDMessageVideo.class])
		return ((TDMessageVideo *)content).hasSpoiler;
	if ([content isKindOfClass:TDMessageAnimation.class])
		return ((TDMessageAnimation *)content).hasSpoiler;
	return NO;
}

NSString *TGServiceCallTitle(TDMessageCall *call, BOOL mine) {
	TDCallDiscardReasonKind reason = call.discardReason.kind;
	BOOL video = call.isVideo;
	BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed;
	BOOL declined = reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;

	if (missed || declined)
		return mine ? (video ? TGStr_Notification_VideoCallCanceled()
							 : TGStr_Notification_CallCanceled())
					: (video ? TGStr_Notification_VideoCallMissed()
							 : TGStr_Notification_CallMissed());
	return mine ? (video ? TGStr_Notification_VideoCallOutgoing()
						 : TGStr_Notification_CallOutgoing())
				: (video ? TGStr_Notification_VideoCallIncoming()
						 : TGStr_Notification_CallIncoming());
}

NSString *TGServiceGroupCallTitle(TDMessageGroupCall *call, BOOL mine) {
	if (call.wasMissed)
		return mine ? TGStr_Chat_CallMessage_DeclinedGroupCall()
					: TGStr_Chat_CallMessage_MissedGroupCall();
	return mine ? TGStr_Chat_CallMessage_OutgoingGroupCall()
				: TGStr_Chat_CallMessage_IncomingGroupCall();
}

@implementation TGMessagePresentation

+ (nullable instancetype)presentationOfFlat:(nullable NSDictionary *)flat context:(TGFlattenContext *)context {
	return flat ? [[self alloc] initWithMessage:TGMessageModel(flat) flat:flat context:context] : nil;
}

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat context:(TGFlattenContext *)context {
	self = [super init];
	if (self) {
		_message = message;
		_flat = [flat copy];
		_destructAt = TGDestructDeadlineFromRemaining(message.selfDestructIn, context.now);
		_liveExpiresAt = [message.content isKindOfClass:TDMessageLiveLocation.class]
			? TGDestructDeadlineFromRemaining(((TDMessageLiveLocation *)message.content).expiresIn, context.now)
			: 0;
		TDChecklist *checklist = TGChecklistOf(message.content);
		_checklistTasks = checklist ? TGChecklistTaskDictionaries(checklist, context) : nil;
		_hasSpoiler = TGContentHasSpoiler(message.content) ||
			(message.restrictionInfo.hasSensitiveContent && !context.ignoresSensitiveContentRestrictions);
	}
	return self;
}

- (nullable NSString *)restrictionReason {
	return self.message.restrictionInfo.restrictionReason;
}

- (nullable NSDictionary *)minithumbnail {
	TDMessageContent *content = self.message.content;
	TDMinithumbnail *thumbnail = nil;
	if ([content isKindOfClass:TDMessagePhoto.class])
		thumbnail = ((TDMessagePhoto *)content).photo.minithumbnail;
	else if ([content isKindOfClass:TDMessageVideo.class])
		thumbnail = ((TDMessageVideo *)content).video.minithumbnail;
	else if ([content isKindOfClass:TDMessageVideoNote.class])
		thumbnail = ((TDMessageVideoNote *)content).videoNote.minithumbnail;
	else if ([content isKindOfClass:TDMessageAnimation.class])
		thumbnail = ((TDMessageAnimation *)content).animation.minithumbnail;
	else if ([content isKindOfClass:TDMessageDocument.class])
		thumbnail = ((TDMessageDocument *)content).document.minithumbnail;
	else if ([content isKindOfClass:TDMessageChatChangePhoto.class]) {
		TDChatPhoto *photo = ((TDMessageChatChangePhoto *)content).photo;
		thumbnail = photo.sizes.count ? photo.minithumbnail : nil;
	}
	return thumbnail.rawJSON;
}

- (NSInteger)livePeriod {
	TDMessageContent *content = self.message.content;
	if ([content isKindOfClass:TDMessageLiveLocation.class])
		return ((TDMessageLiveLocation *)content).location.livePeriod;
	return 0;
}

- (nullable NSString *)checklistTitle {
	TDChecklist *checklist = TGChecklistOf(self.message.content);
	return checklist ? (checklist.title.text ?: TGStr_Attachment_Todo()) : nil;
}

- (BOOL)checklistCanAdd {
	return TGChecklistOf(self.message.content).canAddTasks;
}

- (BOOL)checklistCanMark {
	return TGChecklistOf(self.message.content).canMarkTasksAsDone;
}

- (BOOL)checklistOthersCanAdd {
	return TGChecklistOf(self.message.content).othersCanAddTasks;
}

- (BOOL)checklistOthersCanMark {
	return TGChecklistOf(self.message.content).othersCanMarkTasksAsDone;
}

- (nullable TDLocation *)location {
	TDMessageContent *content = self.message.content;
	if ([content isKindOfClass:TDMessageLocation.class])
		return ((TDMessageLocation *)content).location;
	if ([content isKindOfClass:TDMessageVenue.class])
		return ((TDMessageVenue *)content).venue.location;
	if ([content isKindOfClass:TDMessageLiveLocation.class])
		return ((TDMessageLiveLocation *)content).location.location;
	return nil;
}

- (NSString *)albumId {
	int64_t album = self.message.mediaAlbumId;
	return album ? [NSString stringWithFormat:@"%lld", (long long)album] : @"";
}

- (int64_t)effectId {
	return self.message.effectId;
}

- (NSArray *)commentReplierIds {
	NSMutableArray *ids = [NSMutableArray array];
	for (TDMessageSender *sender in self.message.interactionInfo.replyInfo.recentReplierIds) {
		if ([sender isKindOfClass:TDMessageSenderUser.class])
			[ids addObject:@(((TDMessageSenderUser *)sender).userId)];
	}
	return ids;
}

- (NSString *)giftCode {
	TDMessageContent *content = self.message.content;
	if (![content isKindOfClass:TDMessagePremiumGiftCode.class])
		return @"";
	return ((TDMessagePremiumGiftCode *)content).code ?: @"";
}

- (nullable NSDictionary *)linkPreviewOptions {
	TDMessageContent *content = self.message.content;
	if (![content isKindOfClass:TDMessageText.class])
		return nil;
	return ((TDMessageText *)content).linkPreviewOptions.rawJSON;
}

- (NSString *)factCheckText {
	return self.message.factCheck.text.text ?: @"";
}

- (BOOL)isEqual:(id)object {
	return [object isKindOfClass:TGMessagePresentation.class] && [self.flat isEqualToDictionary:[object flat]];
}

- (NSUInteger)hash {
	return self.flat.hash;
}

- (nullable NSString *)callTitle {
	TDMessageContent *content = self.message.content;
	if ([content isKindOfClass:TDMessageCall.class])
		return TGServiceCallTitle((TDMessageCall *)content, self.message.isOutgoing);
	if ([content isKindOfClass:TDMessageGroupCall.class])
		return TGServiceGroupCallTitle((TDMessageGroupCall *)content, self.message.isOutgoing);
	return nil;
}

- (NSInteger)callDuration {
	TDMessageContent *content = self.message.content;
	if ([content isKindOfClass:TDMessageCall.class]) {
		TDMessageCall *call = (TDMessageCall *)content;
		TDCallDiscardReasonKind reason = call.discardReason.kind;
		BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed ||
			reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;
		return missed ? 0 : call.duration;
	}
	if ([content isKindOfClass:TDMessageGroupCall.class]) {
		TDMessageGroupCall *call = (TDMessageGroupCall *)content;
		return call.wasMissed || call.isActive ? 0 : call.duration;
	}
	return 0;
}

@end

#import "TGMessagePresentation.h"
#import "TGMessageModel.h"
#import "TDLib.h"
#import "TGStrings.h"
#import "TGFlattenMessage.h"
#import "TGPageBlocks.h"
#import "TGMessagesDerivation.h"
#import "TGDisappearingMedia.h"
#import "TGChatDerivation.h"
#import <math.h>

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

static TDRichMessage *TGRichMessageOf(TDMessageContent *content) {
	return [content isKindOfClass:TDMessageRichMessage.class] ? ((TDMessageRichMessage *)content).message : nil;
}

static NSString *TGRichBlockText(NSArray<TDPageBlock *> *blocks, TDPageBlockKind kind) {
	for (TDPageBlock *block in blocks) {
		NSString *text = block.kind == kind ? TGPageBlockPlainText(block) : nil;
		if (text.length)
			return text;
	}
	return @"";
}

static BOOL TGRichSnippetKind(TDPageBlockKind kind) {
	return kind == TDPageBlockKindPageBlockParagraph || kind == TDPageBlockKindPageBlockHeader ||
		kind == TDPageBlockKindPageBlockSubheader || kind == TDPageBlockKindPageBlockBlockQuote ||
		kind == TDPageBlockKindPageBlockPullQuote || kind == TDPageBlockKindPageBlockFooter;
}

static NSString *TGRichSnippet(NSArray<TDPageBlock *> *blocks) {
	NSMutableString *snippet = [NSMutableString string];
	for (TDPageBlock *block in blocks) {
		if (snippet.length >= 240 || !TGRichSnippetKind(block.kind))
			continue;
		NSString *text = TGPageBlockPlainText(block);
		if (!text.length)
			continue;
		if (snippet.length)
			[snippet appendString:@"  "];
		[snippet appendString:text];
	}
	return snippet;
}

static TDPageBlock *TGRichCoverBlock(NSArray<TDPageBlock *> *blocks) {
	for (TDPageBlock *block in blocks) {
		BOOL media = block.kind == TDPageBlockKindPageBlockPhoto || block.kind == TDPageBlockKindPageBlockCover;
		if (media && TGPageMediaFileId(block).longLongValue)
			return block;
	}
	return nil;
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

NSString *TGRichMessageTitle(TDMessageContent *content) {
	return TGRichBlockText(TGRichMessageOf(content).blocks, TDPageBlockKindPageBlockTitle);
}

static NSString *const kTGSlowModeWaitPrefix = @"SLOWMODE_WAIT_";

static NSString *TGSendFailureDurationText(NSInteger seconds) {
	seconds = MAX(seconds, (NSInteger)1);
	if (seconds < 60)
		return TGStr_MessageTimer_Seconds(seconds);
	if (seconds < 3600) {
		NSInteger minutes = (seconds + 59) / 60;
		return TGStr_MessageTimer_Minutes(minutes);
	}
	NSInteger hours = (seconds + 3599) / 3600;
	return TGStr_MessageTimer_Hours(hours);
}

static TDMessageSendingStateFailed *TGSendingFailureOf(TDMessageSendingState *state) {
	return [state isKindOfClass:TDMessageSendingStateFailed.class] ? (TDMessageSendingStateFailed *)state : nil;
}

NSString *TGSendFailureMessage(TDMessageSendingState *sendingState, BOOL slowModeActiveForChat) {
	TDMessageSendingStateFailed *failure = TGSendingFailureOf(sendingState);
	if (!failure)
		return nil;

	NSString *errorMessage = failure.error.message;
	double retryAfter = failure.retryAfter;

	if ([errorMessage hasPrefix:kTGSlowModeWaitPrefix]) {
		NSInteger seconds = [[errorMessage substringFromIndex:kTGSlowModeWaitPrefix.length] integerValue];
		if (seconds <= 0 && retryAfter > 0)
			seconds = (NSInteger)ceil(retryAfter);
		return TGStr_Toast_SlowModeWaitFormat(TGSendFailureDurationText(seconds));
	}

	NSInteger requiredPaidMessageStarCount = failure.requiredPaidMessageStarCount;
	if (requiredPaidMessageStarCount > 0) {
		NSString *starsText = TGStr_Chat_PaidMessage_Confirm_Text_Stars(requiredPaidMessageStarCount);
		return TGStr_Chat_PaidMessage_RequiredAmount(starsText);
	}

	if (retryAfter > 0) {
		NSInteger seconds = (NSInteger)ceil(retryAfter);
		if (slowModeActiveForChat) {
			return TGStr_Toast_SlowModeWaitFormat(TGSendFailureDurationText(seconds));
		}
		return TGStr_Toast_PleaseWaitBeforeSendingFormat(TGSendFailureDurationText(seconds));
	}

	return errorMessage.length ? errorMessage : nil;
}

static NSString *TGReplyOriginName(TGFlattenContext *context, TDMessageOrigin *origin) {
	NSString *signature = nil;
	switch (origin.kind) {
		case TDMessageOriginKindMessageOriginUser:
			return context.userName ? context.userName(((TDMessageOriginUser *)origin).senderUserId) : nil;
		case TDMessageOriginKindMessageOriginHiddenUser:
			return ((TDMessageOriginHiddenUser *)origin).senderName;
		case TDMessageOriginKindMessageOriginChannel:
			signature = ((TDMessageOriginChannel *)origin).authorSignature;
			break;
		case TDMessageOriginKindMessageOriginChat:
			signature = ((TDMessageOriginChat *)origin).authorSignature;
			break;
		case TDMessageOriginKindUnknown:
			break;
	}
	return signature.length ? signature : nil;
}

@interface TGMessagePresentation ()

- (void)deriveReplyWithContext:(TGFlattenContext *)context;
- (void)deriveForwardWithContext:(TGFlattenContext *)context;
- (void)deriveServiceWithContext:(TGFlattenContext *)context;

@end

@implementation TGMessagePresentation

+ (nullable instancetype)presentationOfFlat:(nullable NSDictionary *)flat context:(TGFlattenContext *)context {
	return flat ? [[self alloc] initWithMessage:TGMessageModel(flat) flat:flat context:context] : nil;
}

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat context:(TGFlattenContext *)context {
	self = [super init];
	if (self) {
		_message = message;
		_flat = [flat copy];
		_messageId = @(message.identifier);
		_kind = message.content.typeName ?: @"";
		_date = @(message.date);
		_destructAt = TGDestructDeadlineFromRemaining(message.selfDestructIn, context.now);
		_liveExpiresAt = [message.content isKindOfClass:TDMessageLiveLocation.class]
			? TGDestructDeadlineFromRemaining(((TDMessageLiveLocation *)message.content).expiresIn, context.now)
			: 0;
		TDChecklist *checklist = TGChecklistOf(message.content);
		_checklistTasks = checklist ? TGChecklistTaskDictionaries(checklist, context) : nil;
		TDRichMessage *rich = TGRichMessageOf(message.content);
		_richMessageBlocks = rich.blocks ?: @[];
		_richMessageIsFull = rich ? (rich.isFull || !_richMessageBlocks.count) : YES;
		_richMessageIsRtl = rich.isRtl;
		_richKicker = TGRichBlockText(_richMessageBlocks, TDPageBlockKindPageBlockKicker);
		_richTitle = TGRichMessageTitle(message.content);
		_richSubtitle = TGRichBlockText(_richMessageBlocks, TDPageBlockKindPageBlockSubtitle);
		_richSnippet = TGRichSnippet(_richMessageBlocks);
		TDPageBlock *cover = TGRichCoverBlock(_richMessageBlocks);
		if (cover) {
			NSInteger width = 0, height = 0;
			TGPageMediaSize(cover, &width, &height);
			_richCoverFileId = TGPageMediaFileId(cover);
			_richCoverW = @(width);
			_richCoverH = @(height);
		}
		TDMessageSendingStateFailed *failure = TGSendingFailureOf(message.sendingState);
		_canRetry = failure.canRetry;
		_needAnotherReplyQuote = failure.needAnotherReplyQuote;
		_needDropReply = failure.needDropReply;
		_requiredPaidMessageStarCount = failure.requiredPaidMessageStarCount;
		BOOL slowModeActiveForChat = [context.slowModeDelayByChatId[@(message.chatId)] integerValue] > 0;
		_sendErrorMessage = TGSendFailureMessage(message.sendingState, slowModeActiveForChat) ?: @"";
		[self deriveReplyWithContext:context];
		[self deriveForwardWithContext:context];
		_reactionChips = context.reactionChips ? context.reactionChips(message.interactionInfo, message.chatId) : @[];
		_reactions = context.reactionSummary ? (context.reactionSummary(_reactionChips) ?: @"") : @"";
		[self deriveServiceWithContext:context];
		_hasSpoiler = TGContentHasSpoiler(message.content) ||
			(message.restrictionInfo.hasSensitiveContent && !context.ignoresSensitiveContentRestrictions);
	}
	return self;
}

- (void)deriveReplyWithContext:(TGFlattenContext *)context {
	_replyText = @"";
	_replyKindLabel = @"";
	_replyAuthor = @"";
	TDMessageReplyTo *replyTo = self.message.replyTo;
	switch (replyTo.kind) {
		case TDMessageReplyToKindMessageReplyToMessage: {
			TDMessageReplyToMessage *reply = (TDMessageReplyToMessage *)replyTo;
			_replyId = reply.messageId ? @(reply.messageId) : nil;
			_replyChatId = reply.chatId;
			_replyText = reply.quote.text.text ?: @"";
			_replyIsFragment = _replyText.length && reply.quote.isManual;
			_replyKindLabel = TGMessageContentKindLabel(reply.content) ?: @"";
			if (!_replyText.length && reply.content && !TGMediaContentDisappears(reply.content)) {
				TDFormattedText *body = TGMessageContentText(reply.content) ?: TGMessageContentCaption(reply.content);
				if (body.text.length)
					_replyText = body.text;
			}
			_replyAuthor = TGReplyOriginName(context, reply.origin) ?: @"";
			break;
		}
		case TDMessageReplyToKindMessageReplyToStory: {
			TDMessageReplyToStory *story = (TDMessageReplyToStory *)replyTo;
			_replyId = @(story.storyId);
			_replyKindLabel = TGStr_Message_ReplyToStory();
			_replyText = _replyKindLabel;
			_replyAuthor = TGServiceTitleForChat(context, story.storyPosterChatId) ?: @"";
			break;
		}
		case TDMessageReplyToKindUnknown:
			break;
	}
}

- (void)deriveForwardWithContext:(TGFlattenContext *)context {
	TDMessageForwardInfo *forwardInfo = self.message.forwardInfo;
	TDMessageOrigin *origin = forwardInfo.origin;
	NSString *forwardFrom = nil;
	switch (origin.kind) {
		case TDMessageOriginKindMessageOriginUser: {
			_forwardUserId = ((TDMessageOriginUser *)origin).senderUserId;
			forwardFrom = (context.userName ? context.userName(_forwardUserId) : nil)
				?: TGStr_Notification_ForwardFromUnknownUser();
			break;
		}
		case TDMessageOriginKindMessageOriginHiddenUser: {
			forwardFrom = ((TDMessageOriginHiddenUser *)origin).senderName;
			break;
		}
		case TDMessageOriginKindMessageOriginChannel: {
			TDMessageOriginChannel *channel = (TDMessageOriginChannel *)origin;
			forwardFrom = channel.authorSignature.length ? channel.authorSignature : TGStr_Notification_ForwardFromUnknownChannel();
			_forwardChatId = channel.chatId;
			_forwardMessageId = channel.messageId;
			break;
		}
		case TDMessageOriginKindMessageOriginChat: {
			TDMessageOriginChat *chat = (TDMessageOriginChat *)origin;
			forwardFrom = chat.authorSignature.length ? chat.authorSignature : TGStr_Notification_ForwardFromUnknownChat();
			_forwardChatId = chat.senderChatId;
			break;
		}
		case TDMessageOriginKindUnknown:
			break;
	}
	_forwardFrom = forwardFrom ?: @"";
	TDForwardSource *forwardSource = forwardInfo.source;
	if (forwardSource && !_forwardMessageId) {
		if (forwardSource.chatId && forwardSource.messageId && (!_forwardChatId || _forwardChatId == forwardSource.chatId)) {
			_forwardChatId = forwardSource.chatId;
			_forwardMessageId = forwardSource.messageId;
		}
	}
}

- (void)deriveServiceWithContext:(TGFlattenContext *)context {
	int64_t actorId = TGPresentationSenderId(self.message.senderId);
	NSString *knownActor = actorId ? (context.userName ? context.userName(actorId) : nil) : nil;
	if (!knownActor.length)
		knownActor = TGServiceTitleForChat(context, actorId);
	BOOL namedActor = knownActor.length > 0;
	NSString *actorName = namedActor ? knownActor : @"Someone";
	TDChat *chat = context.chatsById[@(self.message.chatId)];
	NSString *line = TGServiceLine(context, self.message, self.kind, actorName, namedActor,
		self.message.isOutgoing, TGChatIsChannel(chat), TGChatIsSecret(chat));
	_serviceNamesAuthor = line != nil;
	_isService = line != nil && !self.restrictionReason.length;
	_serviceActor = _isService ? actorName : @"";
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

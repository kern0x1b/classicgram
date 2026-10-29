#import "TGMessageItemBuilder.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMessageItem.h"
#import "TGMessageItemResolvedInputs.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"
#import "TGDisappearingMedia.h"
#import "TGBubbleCellCatalogue.h"
#import "TGMessage.h"
#import "TGTextContent.h"
#import "TGPhotoContent.h"
#import "TGVideoContent.h"
#import "TGAnimationContent.h"
#import "TGDocumentContent.h"
#import "TGAudioContent.h"
#import "TGContactContent.h"
#import "TGVoiceNoteContent.h"
#import "TGVideoNoteContent.h"
#import "TGServiceContent.h"
#import "TGCallContent.h"
#import "TGRichMessageContent.h"
#import "TGPollContent.h"
#import "TGPollOption.h"
#import "TGChecklistContent.h"
#import "TGChecklistTask.h"
#import "TGLocationContent.h"
#import "TGVenueContent.h"
#import "TGLiveLocationContent.h"

static NSInteger TGFlatInteger(NSDictionary *flat, NSString *key) {
	id value = flat[key];
	return [value isKindOfClass:NSNumber.class] ? [value integerValue] : 0;
}

static double TGFlatDouble(NSDictionary *flat, NSString *key) {
	id value = flat[key];
	return [value isKindOfClass:NSNumber.class] ? [value doubleValue] : 0;
}

static TGMessageContentKind TGMessageItemBuilderKind(NSDictionary *flat, BOOL isService) {
	if (isService)
		return TGMessageContentKindService;
	NSString *restrictionReason = flat[@"restrictionReason"];
	if ([restrictionReason isKindOfClass:NSString.class] && restrictionReason.length)
		return TGMessageContentKindText;
	NSString *kind = flat[@"kind"];
	if ([kind isEqualToString:@"messageText"])
		return TGMessageContentKindText;
	if ([kind isEqualToString:@"messagePhoto"])
		return TGMessageContentKindPhoto;
	if ([kind isEqualToString:@"messageVideo"])
		return TGMessageContentKindVideo;
	if ([kind isEqualToString:@"messageAnimation"])
		return TGMessageContentKindAnimation;
	if ([kind isEqualToString:@"messageDocument"])
		return TGMessageContentKindDocument;
	if ([kind isEqualToString:@"messageAudio"])
		return TGMessageContentKindAudio;
	if ([kind isEqualToString:@"messageContact"])
		return TGMessageContentKindContact;
	if ([kind isEqualToString:@"messageVoiceNote"])
		return TGMessageContentKindVoiceNote;
	if ([kind isEqualToString:@"messageVideoNote"])
		return TGMessageContentKindVideoNote;
	if ([kind isEqualToString:@"messageCall"] || [kind isEqualToString:@"messageGroupCall"])
		return TGMessageContentKindCall;
	if ([kind isEqualToString:@"messageRichMessage"])
		return TGMessageContentKindRichMessage;
	if ([kind isEqualToString:@"messagePoll"])
		return TGMessageContentKindPoll;
	if ([kind isEqualToString:@"messageChecklist"])
		return TGMessageContentKindChecklist;
	if ([kind isEqualToString:@"messageLocation"])
		return TGMessageContentKindLocation;
	if ([kind isEqualToString:@"messageVenue"])
		return TGMessageContentKindVenue;
	if ([kind isEqualToString:@"messageLiveLocation"])
		return TGMessageContentKindLiveLocation;
	if ([kind isEqualToString:@"messageExpiredPhoto"] ||
		[kind isEqualToString:@"messageExpiredVideo"] ||
		[kind isEqualToString:@"messageExpiredVoiceNote"] ||
		[kind isEqualToString:@"messageExpiredVideoNote"])
		return TGMessageContentKindExpiredMedia;
	return TGMessageContentKindUnsupported;
}

static TGMessageContent *TGMessageItemBuilderContent(NSDictionary *flat, TGMessageContentKind kind) {
	switch (kind) {
		case TGMessageContentKindText:
			return [TGTextContent new];
		case TGMessageContentKindPhoto: {
			NSNumber *fileId = [flat[@"photoId"] isKindOfClass:NSNumber.class] ? flat[@"photoId"] : nil;
			TGPhotoContent *photoContent = [TGPhotoContent alloc];
			return [photoContent initWithFileId:fileId ? fileId.longLongValue : 0
										  width:TGFlatInteger(flat, @"photoWidth")
										 height:TGFlatInteger(flat, @"photoHeight")
										  sizes:@[]
								  minithumbnail:nil];
		}
		case TGMessageContentKindVideo: {
			NSNumber *fileId = [flat[@"docId"] isKindOfClass:NSNumber.class] ? flat[@"docId"] : nil;
			NSNumber *thumbId = [flat[@"photoId"] isKindOfClass:NSNumber.class] ? flat[@"photoId"] : nil;
			TGVideoContent *videoContent = [TGVideoContent alloc];
			return [videoContent initWithFileId:fileId ? fileId.longLongValue : 0
								thumbnailFileId:thumbId ? thumbId.longLongValue : 0
									   fileName:flat[@"docName"] ?: @""
									   mimeType:flat[@"docMime"] ?: @""
										  width:TGFlatInteger(flat, @"photoWidth")
										 height:TGFlatInteger(flat, @"photoHeight")
									   duration:[flat[@"duration"] integerValue]
								  minithumbnail:nil
							  supportsStreaming:((TDMessageVideo *)TGMessageModel(flat).content).video.supportsStreaming];
		}
		case TGMessageContentKindAnimation: {
			NSNumber *fileId = [flat[@"docId"] isKindOfClass:NSNumber.class] ? flat[@"docId"] : nil;
			NSNumber *thumbId = [flat[@"photoId"] isKindOfClass:NSNumber.class] ? flat[@"photoId"] : nil;
			TGAnimationContent *animationContent = [TGAnimationContent alloc];
			return [animationContent initWithFileId:fileId ? fileId.longLongValue : 0
									thumbnailFileId:thumbId ? thumbId.longLongValue : 0
										   fileName:flat[@"docName"] ?: @""
										   mimeType:flat[@"docMime"] ?: @""
											  width:TGFlatInteger(flat, @"photoWidth")
											 height:TGFlatInteger(flat, @"photoHeight")
										   duration:[flat[@"duration"] integerValue]
									  minithumbnail:nil];
		}
		case TGMessageContentKindDocument: {
			NSNumber *fileId = [flat[@"docId"] isKindOfClass:NSNumber.class] ? flat[@"docId"] : nil;
			NSNumber *thumbId = [flat[@"photoId"] isKindOfClass:NSNumber.class] ? flat[@"photoId"] : nil;
			TGDocumentContent *documentContent = [TGDocumentContent alloc];
			return [documentContent initWithFileId:fileId ? fileId.longLongValue : 0
								   thumbnailFileId:thumbId ? thumbId.longLongValue : 0
										  fileName:flat[@"docName"] ?: @""
										  mimeType:flat[@"docMime"] ?: @""
									 fileExtension:flat[@"docExtension"] ?: @""
											  size:[flat[@"docSize"] longLongValue]
									downloadedSize:[flat[@"docDownloadedSize"] longLongValue]
									  isDownloaded:[flat[@"docLocal"] boolValue]
									 isDownloading:[flat[@"docDownloading"] boolValue]
										 localPath:flat[@"docPath"] ?: @""
									 minithumbnail:nil];
		}
		case TGMessageContentKindAudio: {
			NSNumber *fileId = [flat[@"docId"] isKindOfClass:NSNumber.class] ? flat[@"docId"] : nil;
			TDMessageContent *typed = TGMessageModel(flat).content;
			int64_t coverId = [typed isKindOfClass:TDMessageAudio.class] ? ((TDMessageAudio *)typed).audio.albumCoverThumbnail.file.identifier : 0;
			TGAudioContent *audioContent = [TGAudioContent alloc];
			return [audioContent initWithFileId:fileId ? fileId.longLongValue : 0
									   fileName:flat[@"docName"] ?: @""
									   mimeType:flat[@"docMime"] ?: @""
							   albumCoverFileId:coverId
										   size:[flat[@"docSize"] longLongValue]
										isLocal:[flat[@"docLocal"] boolValue]
										  title:flat[@"audioTitle"] ?: @""
									  performer:flat[@"audioPerformer"] ?: @""
									   duration:[flat[@"duration"] integerValue]];
		}
		case TGMessageContentKindContact: {
			TGContactContent *contactContent = [TGContactContent alloc];
			TDContact *contact = ((TDMessageContact *)TGMessageModel(flat).content).contact;
			return [contactContent initWithFirstName:contact.firstName ?: @""
											lastName:contact.lastName ?: @""
										 phoneNumber:contact.phoneNumber ?: @""
											  userId:contact.userId
											   vcard:contact.vcard ?: @""];
		}
		case TGMessageContentKindVoiceNote: {
			NSData *waveform = [flat[@"waveform"] isKindOfClass:NSData.class] ? flat[@"waveform"] : nil;
			TGVoiceNoteContent *voiceNoteContent = [TGVoiceNoteContent alloc];
			return [voiceNoteContent initWithFileId:[flat[@"docId"] longLongValue]
										   duration:[flat[@"duration"] integerValue]
										   waveform:waveform];
		}
		case TGMessageContentKindVideoNote: {
			NSNumber *thumbId = [flat[@"photoId"] isKindOfClass:NSNumber.class] ? flat[@"photoId"] : nil;
			TGVideoNoteContent *videoNoteContent = [TGVideoNoteContent alloc];
			return [videoNoteContent initWithFileId:[flat[@"docId"] longLongValue]
									thumbnailFileId:thumbId ? thumbId.longLongValue : 0
										   duration:[flat[@"duration"] integerValue]
									  minithumbnail:nil];
		}
		case TGMessageContentKindCall: {
			TDMessageContent *typed = TGMessageModel(flat).content;
			BOOL isGroupCall = [typed isKindOfClass:TDMessageGroupCall.class];
			TGCallContentState callState = TGCallContentStateAnswered;
			if (!isGroupCall && ((TDMessageCall *)typed).discardReason.kind == TDCallDiscardReasonKindCallDiscardReasonDeclined)
				callState = TGCallContentStateDeclined;
			else if (isGroupCall ? ((TDMessageGroupCall *)typed).wasMissed : ((TDMessageCall *)typed).discardReason.kind == TDCallDiscardReasonKindCallDiscardReasonMissed)
				callState = TGCallContentStateMissed;
			return [[TGCallContent alloc] initWithState:callState isGroupCall:isGroupCall];
		}
		case TGMessageContentKindRichMessage: {
			NSNumber *coverFileId = [flat[@"richCoverFileId"] isKindOfClass:NSNumber.class]
				? flat[@"richCoverFileId"]
				: nil;
			NSNumber *coverW = [flat[@"richCoverW"] isKindOfClass:NSNumber.class]
				? flat[@"richCoverW"]
				: nil;
			NSNumber *coverH = [flat[@"richCoverH"] isKindOfClass:NSNumber.class]
				? flat[@"richCoverH"]
				: nil;
			NSArray *rawBlocks = [flat[@"richMessageBlocks"] isKindOfClass:NSArray.class]
				? flat[@"richMessageBlocks"]
				: @[];
			TGRichMessageContent *richMessageContent = [TGRichMessageContent alloc];
			return [richMessageContent initWithRawBlocks:rawBlocks
											  isFullView:[flat[@"richMessageIsFull"] boolValue]
										   isRightToLeft:[flat[@"richMessageIsRtl"] boolValue]
												  kicker:flat[@"richKicker"] ?: @""
												   title:flat[@"richTitle"] ?: @""
												subtitle:flat[@"richSubtitle"] ?: @""
												 snippet:flat[@"richSnippet"] ?: @""
											 coverFileId:coverFileId ? coverFileId.longLongValue : 0
											  coverWidth:coverW ? coverW.integerValue : 0
											 coverHeight:coverH ? coverH.integerValue : 0];
		}
		case TGMessageContentKindPoll: {
			TDPoll *poll = TGMessagePoll(flat);
			TDMessagePoll *messagePoll = [TGMessageModel(flat).content isKindOfClass:TDMessagePoll.class]
				? (TDMessagePoll *)TGMessageModel(flat).content
				: nil;
			TDPollTypeQuiz *quiz = poll.type.kind == TDPollTypeKindPollTypeQuiz ? (TDPollTypeQuiz *)poll.type : nil;
			NSInteger correctOptionId = quiz.correctOptionIds.firstObject ? quiz.correctOptionIds.firstObject.integerValue : -1;
			NSMutableArray<TGPollOption *> *options = [NSMutableArray arrayWithCapacity:poll.options.count];
			for (TDPollOption *option in poll.options) {
				TGPollOption *pollOption = [TGPollOption alloc];
				pollOption = [pollOption initWithOptionId:option.identifier ?: @""
													 text:option.text.text ?: @""
										   votePercentage:option.votePercentage
												 isChosen:option.isChosen];
				[options addObject:pollOption];
			}
			TGPollContent *pollContent = [TGPollContent alloc];
			return [pollContent initWithQuestion:poll.question.text ?: @""
										 options:options
								 totalVoterCount:poll.totalVoterCount
										isClosed:poll.isClosed
									 isAnonymous:poll.isAnonymous
									canAddOption:messagePoll.canAddOption
										  isQuiz:quiz != nil
						   allowsMultipleAnswers:poll.allowsMultipleAnswers
								  allowsRevoting:poll.allowsRevoting
								 correctOptionId:correctOptionId
									 explanation:quiz.explanation.text ?: @""
							 explanationEntities:[flat[@"pollExplanationEntities"] isKindOfClass:NSArray.class]
					? flat[@"pollExplanationEntities"]
					: @[]];
		}
		case TGMessageContentKindChecklist: {
			NSArray *rawTasks = [flat[@"checklistTasks"] isKindOfClass:NSArray.class]
				? flat[@"checklistTasks"]
				: @[];
			NSMutableArray<TGChecklistTask *> *tasks = [NSMutableArray arrayWithCapacity:rawTasks.count];
			for (NSDictionary *task in rawTasks) {
				if (![task isKindOfClass:NSDictionary.class])
					continue;
				[tasks addObject:[[TGChecklistTask alloc]
									 initWithTaskId:[task[@"id"] longLongValue]
											   text:[task[@"text"] isKindOfClass:NSString.class] ? task[@"text"] : @""
											 isDone:[task[@"done"] boolValue]]];
			}
			TGChecklistContent *checklistContent = [TGChecklistContent alloc];
			return [checklistContent initWithTitle:flat[@"checklistTitle"] ?: TGStr_Attachment_Todo()
											 tasks:tasks
									   canAddTasks:[flat[@"checklistCanAdd"] boolValue]
								canMarkTasksAsDone:[flat[@"checklistCanMark"] boolValue]
								 othersCanAddTasks:[flat[@"checklistOthersCanAdd"] boolValue]
						  othersCanMarkTasksAsDone:[flat[@"checklistOthersCanMark"] boolValue]];
		}
		case TGMessageContentKindLocation: {
			TGLocationContent *locationContent = [TGLocationContent alloc];
			return [locationContent initWithLatitude:TGFlatDouble(flat, @"lat")
										   longitude:TGFlatDouble(flat, @"lon")];
		}
		case TGMessageContentKindVenue: {
			TGVenueContent *venueContent = [TGVenueContent alloc];
			return [venueContent initWithLatitude:TGFlatDouble(flat, @"lat")
										longitude:TGFlatDouble(flat, @"lon")
											title:((TDMessageVenue *)TGMessageModel(flat).content).venue.title ?: @""
										  address:((TDMessageVenue *)TGMessageModel(flat).content).venue.address ?: @""];
		}
		case TGMessageContentKindLiveLocation: {
			TGLiveLocationContent *liveLocationContent = [TGLiveLocationContent alloc];
			return [liveLocationContent initWithLatitude:TGFlatDouble(flat, @"lat")
											   longitude:TGFlatDouble(flat, @"lon")
												  period:TGFlatInteger(flat, @"livePeriod")
											   expiresIn:((TDMessageLiveLocation *)TGMessageModel(flat).content).expiresIn
												 heading:((TDMessageLiveLocation *)TGMessageModel(flat).content).location.heading];
		}
		case TGMessageContentKindExpiredMedia:
			return [TGTextContent new];
		case TGMessageContentKindService:
		default:
			return [TGServiceContent new];
	}
}

@implementation TGMessageItemBuilder

+ (TGMessageItem *)itemFromFlatMessage:(NSDictionary *)flat
								chatId:(int64_t)chatId
					   reuseIdentifier:(NSString *)reuseIdentifier
						  albumMembers:(NSArray *)albumMembers
							  resolved:(TGMessageItemResolvedInputs *)resolved {
	return [self itemFromPresentation:[TGMessagePresentation presentationOfFlat:flat] chatId:chatId
					  reuseIdentifier:reuseIdentifier
						 albumMembers:albumMembers
							 resolved:resolved];
}

+ (TGMessageItem *)itemFromPresentation:(TGMessagePresentation *)presentation
								 chatId:(int64_t)chatId
						reuseIdentifier:(NSString *)reuseIdentifier
						   albumMembers:(NSArray *)albumMembers
							   resolved:(TGMessageItemResolvedInputs *)resolved {
	TDMessage *typed = presentation.message;
	NSDictionary *flat = presentation.flat;
	int64_t messageId = typed.identifier;
	int64_t senderId = TGMessageSenderUserId(typed);
	int64_t senderChatId = resolved.senderChatId;
	BOOL isService = [flat[@"service"] boolValue];
	BOOL isOutgoing = typed.isOutgoing;

	TGMessageContentKind kind = TGMessageItemBuilderKind(flat, isService);
	TGMessageContent *content = TGMessageItemBuilderContent(flat, kind);

	NSString *reactionsSummaryText = [flat[@"reactions"] isKindOfClass:NSString.class]
		? flat[@"reactions"]
		: @"";

	TGMessage *message = [TGMessage alloc];
	message = [message initWithMessageId:messageId
								  chatId:chatId
							   chatTitle:@""
								senderId:senderId
									date:typed.date
							  isOutgoing:isOutgoing
						   isChannelPost:[flat[@"channelPost"] boolValue]
						 authorSignature:TGMessageModel(flat).authorSignature ?: @""
								isEdited:TGMessageModel(flat).editDate > 0
							   isService:isService
					  serviceNamesAuthor:[flat[@"serviceNamesAuthor"] boolValue]
						serviceActorName:flat[@"serviceActor"] ?: @""
				   pinnedTargetMessageId:TGMessagePinnedTargetId(flat).longLongValue
				  oldBackgroundMessageId:TGMessageOldBackgroundId(flat).longLongValue
									text:flat[@"text"] ?: @""
								entities:@[]
							 captionText:flat[@"caption"] ?: @""
								 albumId:@""
							   viewCount:[flat[@"views"] integerValue]
							   reactions:@[]
					reactionsSummaryText:reactionsSummaryText
							   sendState:resolved.sendState
								canRetry:[flat[@"canRetry"] boolValue]
							  isViewOnce:TGMessageModel(flat).selfDestructType.kind == TDMessageSelfDestructTypeKindMessageSelfDestructTypeImmediately
						   destructTimer:[flat[@"destructTimer"] integerValue]
							  destructIn:[flat[@"destructIn"] doubleValue]
						   isSecretMedia:TGMediaContentDisappears(TGMessageModel(flat).content)
							  hasSpoiler:[flat[@"hasSpoiler"] boolValue]
						   factCheckText:@""
							   replyInfo:nil
							 forwardInfo:nil
					   suggestedPostInfo:nil
									kind:kind
								 content:content];

	Class cellClass = [TGBubbleCellCatalogue cellClassForReuseIdentifier:reuseIdentifier];

	TGMessageItem *messageItem = [TGMessageItem alloc];
	return [messageItem initWithMessageId:messageId
								   chatId:chatId
								 senderId:senderId
							 senderChatId:senderChatId
								  message:message
							 albumMembers:albumMembers
						  reuseIdentifier:reuseIdentifier
								cellClass:cellClass
							  opensNewDay:resolved.opensNewDay
						carriesUnreadBand:resolved.carriesUnreadBand
						  deliveryWasRead:resolved.deliveryWasRead
								  dayText:resolved.dayText
						senderDisplayName:resolved.senderDisplayName
					   forwardDisplayName:resolved.forwardDisplayName
						viaBotDisplayName:resolved.viaBotDisplayName
				 forwardOriginIsReachable:resolved.forwardOriginIsReachable
					  forwardAvatarUserId:resolved.forwardAvatarUserId
					  forwardAvatarChatId:resolved.forwardAvatarChatId
								 bodyText:resolved.bodyText
						   bodyRichLayout:resolved.bodyRichLayout
								stampText:resolved.stampText
							viewCountText:resolved.viewCountText
							signatureText:TGMessageModel(flat).authorSignature ?: @""
						  serviceLineText:resolved.serviceLineText
						  quoteAuthorText:resolved.quoteAuthorText
							quoteBodyText:resolved.quoteBodyText
						  quoteRichLayout:resolved.quoteRichLayout
						   quoteIsMissing:NO
					   quoteThumbnailSize:resolved.quoteThumbnailSize
						   transcriptText:resolved.transcriptText
						  translationText:nil
							  summaryText:nil
							reactionChips:resolved.reactionChips
						  reactionRowSize:resolved.reactionRowSize
							 commentCount:[flat[@"commentCount"] integerValue]
					 commentLastMessageId:TGMessageModel(flat).interactionInfo.replyInfo.lastMessageId
						commentReplierIds:flat[@"commentReplierIds"] ?: @[]
						 hasCommentThread:TGMessageModel(flat).interactionInfo.replyInfo != nil
							  linkPreview:resolved.linkPreview
					 linkPreviewImageSize:resolved.linkPreviewImageSize
					   richCoverImageSize:CGSizeZero
							  pictureSize:resolved.pictureSize
						pictureLoadFailed:resolved.pictureLoadFailed
						   mediaBadgeText:resolved.mediaBadgeText
					   fileShowsThumbnail:resolved.fileShowsThumbnail
							 fileTileSide:resolved.fileTileSide
							fileTitleText:resolved.fileTitleText
							 fileMetaText:resolved.fileMetaText
						  fileCaptionText:resolved.fileCaptionText
						  fileHasCoverArt:resolved.fileHasCoverArt
					   audioClockTemplate:resolved.audioClockTemplate
					roundNoteDurationText:resolved.roundNoteDurationText
						voiceDurationText:resolved.voiceDurationText
							callTitleText:resolved.callTitleText
						   callDetailText:resolved.callDetailText
						 pollQuestionText:resolved.pollQuestionText
						 pollSubtitleText:resolved.pollSubtitleText
					   checklistTitleText:resolved.checklistTitleText
							   lottiePath:resolved.lottiePath
							   mosaicSize:resolved.mosaicSize
						 mosaicTileFrames:resolved.mosaicTileFrames ?: @[]
					  mosaicTilePositions:resolved.mosaicTilePositions ?: @[]
							 sideRevision:resolved.sideRevision];
}

@end

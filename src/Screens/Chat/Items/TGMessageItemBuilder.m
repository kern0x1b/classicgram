#import "TGMessageItemBuilder.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMessageItem.h"
#import "TGMessageItemResolvedInputs.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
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

TGMessageContentKind TGMessageItemBuilderKind(TDMessageContentKind kind, NSString *restrictionReason, BOOL isService) {
	if (isService)
		return TGMessageContentKindService;
	if ([restrictionReason isKindOfClass:NSString.class] && restrictionReason.length)
		return TGMessageContentKindText;
	if (kind == TDMessageContentKindMessageText)
		return TGMessageContentKindText;
	if (kind == TDMessageContentKindMessagePhoto)
		return TGMessageContentKindPhoto;
	if (kind == TDMessageContentKindMessageVideo)
		return TGMessageContentKindVideo;
	if (kind == TDMessageContentKindMessageAnimation)
		return TGMessageContentKindAnimation;
	if (kind == TDMessageContentKindMessageDocument)
		return TGMessageContentKindDocument;
	if (kind == TDMessageContentKindMessageAudio)
		return TGMessageContentKindAudio;
	if (kind == TDMessageContentKindMessageContact)
		return TGMessageContentKindContact;
	if (kind == TDMessageContentKindMessageVoiceNote)
		return TGMessageContentKindVoiceNote;
	if (kind == TDMessageContentKindMessageVideoNote)
		return TGMessageContentKindVideoNote;
	if (kind == TDMessageContentKindMessageCall || kind == TDMessageContentKindMessageGroupCall)
		return TGMessageContentKindCall;
	if (kind == TDMessageContentKindMessageRichMessage)
		return TGMessageContentKindRichMessage;
	if (kind == TDMessageContentKindMessagePoll)
		return TGMessageContentKindPoll;
	if (kind == TDMessageContentKindMessageChecklist)
		return TGMessageContentKindChecklist;
	if (kind == TDMessageContentKindMessageLocation)
		return TGMessageContentKindLocation;
	if (kind == TDMessageContentKindMessageVenue)
		return TGMessageContentKindVenue;
	if (kind == TDMessageContentKindMessageLiveLocation)
		return TGMessageContentKindLiveLocation;
	if (kind == TDMessageContentKindMessageExpiredPhoto ||
		kind == TDMessageContentKindMessageExpiredVideo ||
		kind == TDMessageContentKindMessageExpiredVoiceNote ||
		kind == TDMessageContentKindMessageExpiredVideoNote)
		return TGMessageContentKindExpiredMedia;
	return TGMessageContentKindUnsupported;
}

static TGMessageContent *TGMessageItemBuilderContent(NSDictionary *flat, TGMessagePresentation *presentation, TGMessageContentKind kind, TGMessageMedia *media) {
	TDLocation *location = presentation.location;
	switch (kind) {
		case TGMessageContentKindText:
			return [TGTextContent new];
		case TGMessageContentKindPhoto: {
			TGPhotoContent *photoContent = [TGPhotoContent alloc];
			return [photoContent initWithFileId:media.thumbnailFileId.longLongValue
										  width:media.width.integerValue
										 height:media.height.integerValue
										  sizes:@[]
								  minithumbnail:nil];
		}
		case TGMessageContentKindVideo: {
			TGVideoContent *videoContent = [TGVideoContent alloc];
			return [videoContent initWithFileId:media.fileId.longLongValue
								thumbnailFileId:media.thumbnailFileId.longLongValue
									   fileName:media.fileName
									   mimeType:media.mimeType
										  width:media.width.integerValue
										 height:media.height.integerValue
									   duration:media.duration
								  minithumbnail:nil
							  supportsStreaming:((TDMessageVideo *)TGMessageModel(flat).content).video.supportsStreaming];
		}
		case TGMessageContentKindAnimation: {
			TGAnimationContent *animationContent = [TGAnimationContent alloc];
			return [animationContent initWithFileId:media.fileId.longLongValue
									thumbnailFileId:media.thumbnailFileId.longLongValue
										   fileName:media.fileName
										   mimeType:media.mimeType
											  width:media.width.integerValue
											 height:media.height.integerValue
										   duration:media.duration
									  minithumbnail:nil];
		}
		case TGMessageContentKindDocument: {
			TGDocumentContent *documentContent = [TGDocumentContent alloc];
			return [documentContent initWithFileId:media.fileId.longLongValue
								   thumbnailFileId:media.thumbnailFileId.longLongValue
										  fileName:media.fileName
										  mimeType:media.mimeType
									 fileExtension:media.fileExtension
											  size:media.fileSize
									downloadedSize:media.downloadedSize
									  isDownloaded:media.isDownloaded
									 isDownloading:media.isDownloading
										 localPath:media.localPath
									 minithumbnail:nil];
		}
		case TGMessageContentKindAudio: {
			TDMessageContent *typed = TGMessageModel(flat).content;
			int64_t coverId = [typed isKindOfClass:TDMessageAudio.class] ? ((TDMessageAudio *)typed).audio.albumCoverThumbnail.file.identifier : 0;
			TGAudioContent *audioContent = [TGAudioContent alloc];
			return [audioContent initWithFileId:media.fileId.longLongValue
									   fileName:media.fileName
									   mimeType:media.mimeType
							   albumCoverFileId:coverId
										   size:media.fileSize
										isLocal:media.isDownloaded
										  title:media.title
									  performer:media.performer
									   duration:media.duration];
		}
		case TGMessageContentKindContact: {
			TGContactContent *contactContent = [TGContactContent alloc];
			TDContact *contact = ((TDMessageContact *)TGMessageModel(flat).content).contact;
			return [contactContent initWithFirstName:contact.firstName
											lastName:contact.lastName
										 phoneNumber:contact.phoneNumber
											  userId:contact.userId
											   vcard:contact.vcard];
		}
		case TGMessageContentKindVoiceNote: {
			TGVoiceNoteContent *voiceNoteContent = [TGVoiceNoteContent alloc];
			return [voiceNoteContent initWithFileId:media.fileId.longLongValue
										   duration:media.duration
										   waveform:media.waveform];
		}
		case TGMessageContentKindVideoNote: {
			TGVideoNoteContent *videoNoteContent = [TGVideoNoteContent alloc];
			return [videoNoteContent initWithFileId:media.fileId.longLongValue
									thumbnailFileId:media.thumbnailFileId.longLongValue
										   duration:media.duration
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
			TGRichMessageContent *richMessageContent = [TGRichMessageContent alloc];
			return [richMessageContent initWithRawBlocks:presentation.richMessageBlocks
											  isFullView:presentation.richMessageIsFull
										   isRightToLeft:presentation.richMessageIsRtl
												  kicker:presentation.richKicker
												   title:presentation.richTitle
												subtitle:presentation.richSubtitle
												 snippet:presentation.richSnippet
											 coverFileId:presentation.richCoverFileId.longLongValue
											  coverWidth:presentation.richCoverW.integerValue
											 coverHeight:presentation.richCoverH.integerValue];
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
				pollOption = [pollOption initWithOptionId:option.identifier
													 text:option.text.text
										   votePercentage:option.votePercentage
												 isChosen:option.isChosen];
				[options addObject:pollOption];
			}
			TGPollContent *pollContent = [TGPollContent alloc];
			return [pollContent initWithQuestion:poll.question.text
										 options:options
								 totalVoterCount:poll.totalVoterCount
										isClosed:poll.isClosed
									 isAnonymous:poll.isAnonymous
									canAddOption:messagePoll.canAddOption
										  isQuiz:quiz != nil
						   allowsMultipleAnswers:poll.allowsMultipleAnswers
								  allowsRevoting:poll.allowsRevoting
								 correctOptionId:correctOptionId
									 explanation:quiz.explanation.text
							 explanationEntities:TGMessagePollExplanationEntities(flat)];
		}
		case TGMessageContentKindChecklist: {
			NSArray *rawTasks = presentation.checklistTasks;
			NSMutableArray<TGChecklistTask *> *tasks = [NSMutableArray arrayWithCapacity:rawTasks.count];
			for (NSDictionary *task in rawTasks) {
				if (![task isKindOfClass:NSDictionary.class])
					continue;
				[tasks addObject:[[TGChecklistTask alloc]
									 initWithTaskId:[task[@"id"] longLongValue]
											   text:[task[@"text"] isKindOfClass:NSString.class] ? task[@"text"] : nil
											 isDone:[task[@"done"] boolValue]]];
			}
			TGChecklistContent *checklistContent = [TGChecklistContent alloc];
			return [checklistContent initWithTitle:presentation.checklistTitle ?: TGStr_Attachment_Todo()
											 tasks:tasks
									   canAddTasks:presentation.checklistCanAdd
								canMarkTasksAsDone:presentation.checklistCanMark
								 othersCanAddTasks:presentation.checklistOthersCanAdd
						  othersCanMarkTasksAsDone:presentation.checklistOthersCanMark];
		}
		case TGMessageContentKindLocation: {
			TGLocationContent *locationContent = [TGLocationContent alloc];
			return [locationContent initWithLatitude:location.latitude
										   longitude:location.longitude];
		}
		case TGMessageContentKindVenue: {
			TGVenueContent *venueContent = [TGVenueContent alloc];
			return [venueContent initWithLatitude:location.latitude
										longitude:location.longitude
											title:((TDMessageVenue *)TGMessageModel(flat).content).venue.title
										  address:((TDMessageVenue *)TGMessageModel(flat).content).venue.address];
		}
		case TGMessageContentKindLiveLocation: {
			TGLiveLocationContent *liveLocationContent = [TGLiveLocationContent alloc];
			return [liveLocationContent initWithLatitude:location.latitude
											   longitude:location.longitude
												  period:((TDMessageLiveLocation *)TGMessageModel(flat).content).location.livePeriod
											   expiresIn:((TDMessageLiveLocation *)TGMessageModel(flat).content).expiresIn
												 heading:((TDMessageLiveLocation *)TGMessageModel(flat).content).location.heading];
		}
		case TGMessageContentKindExpiredMedia:
			return [TGTextContent new];
		case TGMessageContentKindSticker:
		case TGMessageContentKindAnimatedEmoji:
		case TGMessageContentKindDice:
		case TGMessageContentKindGame:
		case TGMessageContentKindInvoice:
		case TGMessageContentKindStory:
		case TGMessageContentKindPaidMedia:
		case TGMessageContentKindUnsupported:
		case TGMessageContentKindUnknown:
		case TGMessageContentKindService:
			return [TGServiceContent new];
	}
}

@implementation TGMessageItemBuilder

+ (TGMessageItem *)itemFromPresentation:(TGMessagePresentation *)presentation
								 chatId:(int64_t)chatId
						cellKind:(TGBubbleCellKind)cellKind
						   albumMembers:(NSArray *)albumMembers
							   resolved:(TGMessageItemResolvedInputs *)resolved {
	TDMessage *typed = presentation.message;
	NSDictionary *flat = presentation.flat;
	int64_t messageId = typed.identifier;
	int64_t senderId = TGMessageSenderUserId(typed);
	int64_t senderChatId = resolved.senderChatId;
	BOOL isService = presentation.isService;
	BOOL isOutgoing = typed.isOutgoing;

	TGMessageContentKind kind = TGMessageItemBuilderKind(presentation.kind, presentation.restrictionReason, isService);
	TGMessageMedia *media = [TGMessageMedia mediaOf:typed];
	TGMessageContent *content = TGMessageItemBuilderContent(flat, presentation, kind, media);

	NSString *reactionsSummaryText = presentation.reactions;

	TGMessage *message = [TGMessage alloc];
	message = [message initWithMessageId:messageId
								  chatId:chatId
							   chatTitle:@""
								senderId:senderId
									date:typed.date
							  isOutgoing:isOutgoing
						   isChannelPost:typed.isChannelPost
						 authorSignature:TGMessageModel(flat).authorSignature
								isEdited:TGMessageModel(flat).editDate > 0
							   isService:isService
					  serviceNamesAuthor:presentation.serviceNamesAuthor
						serviceActorName:presentation.serviceActor
				   pinnedTargetMessageId:TGMessagePinnedTargetId(flat).longLongValue
				  oldBackgroundMessageId:TGMessageOldBackgroundId(flat).longLongValue
									text:presentation.text
								entities:@[]
							 captionText:presentation.caption
								 albumId:@""
							   viewCount:typed.interactionInfo.viewCount
							   reactions:@[]
					reactionsSummaryText:reactionsSummaryText
							   sendState:resolved.sendState
								canRetry:presentation.canRetry
							  isViewOnce:TGMessageModel(flat).selfDestructType.kind == TDMessageSelfDestructTypeKindMessageSelfDestructTypeImmediately
						   destructTimer:TGMessageDestructTimer(typed)
							  destructIn:typed.selfDestructIn
						   isSecretMedia:TGMediaContentDisappears(TGMessageModel(flat).content)
							  hasSpoiler:presentation.hasSpoiler
						   factCheckText:@""
							   replyInfo:nil
							 forwardInfo:nil
					   suggestedPostInfo:nil
									kind:kind
								 content:content];

	Class cellClass = [TGBubbleCellCatalogue cellClassForKind:cellKind];

	TGMessageItem *messageItem = [TGMessageItem alloc];
	return [messageItem initWithMessageId:messageId
								   chatId:chatId
								 senderId:senderId
							 senderChatId:senderChatId
								  message:message
							 albumMembers:albumMembers
						  cellKind:cellKind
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
							signatureText:TGMessageModel(flat).authorSignature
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
							 commentCount:typed.interactionInfo.replyInfo.replyCount
					 commentLastMessageId:TGMessageModel(flat).interactionInfo.replyInfo.lastMessageId
						commentReplierIds:presentation.commentReplierIds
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
						 mosaicTileFrames:resolved.mosaicTileFrames
					  mosaicTilePositions:resolved.mosaicTilePositions
							 sideRevision:resolved.sideRevision];
}

@end

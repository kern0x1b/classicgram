#import "TGMessageMedia.h"
#import "TGMessageModel.h"
#import "TDLib.h"

@implementation TGMessageMediaSize

- (instancetype)initWithFileId:(int64_t)fileId width:(NSInteger)width height:(NSInteger)height {
	self = [super init];
	if (self) {
		_fileId = fileId;
		_width = width;
		_height = height;
	}
	return self;
}

@end

@interface TGMessageMedia ()

@property (nonatomic, readwrite, nullable) NSNumber *fileId;
@property (nonatomic, readwrite, nullable, copy) NSString *uniqueId;
@property (nonatomic, readwrite, nullable) NSNumber *thumbnailFileId;
@property (nonatomic, readwrite, nullable) NSNumber *width;
@property (nonatomic, readwrite, nullable) NSNumber *height;
@property (nonatomic, readwrite, copy) NSArray<TGMessageMediaSize *> *sizes;
@property (nonatomic, readwrite, copy) NSString *fileName;
@property (nonatomic, readwrite, copy) NSString *mimeType;
@property (nonatomic, readwrite, copy) NSString *fileExtension;
@property (nonatomic, readwrite, nullable) TDFile *mainFile;
@property (nonatomic, readwrite) NSInteger duration;
@property (nonatomic, readwrite, copy) NSData *waveform;
@property (nonatomic, readwrite, copy) NSString *title;
@property (nonatomic, readwrite, copy) NSString *performer;
@property (nonatomic, readwrite) int64_t stickerSetId;
@property (nonatomic, readwrite) BOOL isAnimatedSticker;
@property (nonatomic, readwrite) long long fileSize;
@property (nonatomic, readwrite) long long downloadedSize;
@property (nonatomic, readwrite) BOOL isDownloaded;
@property (nonatomic, readwrite) BOOL isDownloading;
@property (nonatomic, readwrite, copy) NSString *localPath;

@end

@implementation TGMessageMedia

- (instancetype)init {
	self = [super init];
	if (self) {
		_sizes = @[];
		_fileName = @"";
		_mimeType = @"";
		_fileExtension = @"";
		_waveform = [NSData data];
		_title = @"";
		_performer = @"";
	}
	return self;
}

static NSNumber *TGMessageMediaId(int64_t identifier) {
	return identifier ? @(identifier) : nil;
}

static NSString *TGMessageMediaFileExtension(NSString *fileName, NSString *mimeType) {
	NSString *extension = fileName.pathExtension;
	if (!extension.length) {
		NSRange slash = [mimeType rangeOfString:@"/" options:NSBackwardsSearch];
		if (slash.location != NSNotFound)
			extension = [mimeType substringFromIndex:slash.location + 1];
	}
	if (extension.length > 4)
		extension = [extension substringToIndex:4];
	return extension.uppercaseString;
}

static void TGMessageMediaSetPhotoSizes(TGMessageMedia *media, NSArray<TDPhotoSize *> *photoSizes) {
	if (!photoSizes.count)
		return;
	TDPhotoSize *last = photoSizes.lastObject;
	media.thumbnailFileId = TGMessageMediaId(last.photo.identifier);
	media.width = @(last.width);
	media.height = @(last.height);
	NSMutableArray<TGMessageMediaSize *> *sizes = [NSMutableArray arrayWithCapacity:photoSizes.count];
	for (TDPhotoSize *size in photoSizes) {
		if (!size.photo.identifier || size.width < 1 || size.height < 1)
			continue;
		[sizes addObject:[[TGMessageMediaSize alloc] initWithFileId:size.photo.identifier
															  width:size.width
															 height:size.height]];
	}
	[sizes sortUsingComparator:^NSComparisonResult(TGMessageMediaSize *a, TGMessageMediaSize *b) {
		if (a.width == b.width)
			return NSOrderedSame;
		return a.width < b.width ? NSOrderedAscending : NSOrderedDescending;
	}];
	media.sizes = sizes;
}

static void TGMessageMediaSetSticker(TGMessageMedia *media, TDSticker *sticker) {
	if (!sticker)
		return;
	int64_t thumbnailId = sticker.thumbnail.file.identifier;
	switch (sticker.format.kind) {
		case TDStickerFormatKindStickerFormatTgs:
			media.fileId = TGMessageMediaId(sticker.sticker.identifier);
			media.thumbnailFileId = TGMessageMediaId(thumbnailId);
			media.isAnimatedSticker = YES;
			break;
		case TDStickerFormatKindStickerFormatWebp:
			media.thumbnailFileId = TGMessageMediaId(sticker.sticker.identifier);
			break;
		case TDStickerFormatKindStickerFormatWebm:
			media.fileId = TGMessageMediaId(sticker.sticker.identifier);
			media.thumbnailFileId = TGMessageMediaId(thumbnailId);
			media.isAnimatedSticker = YES;
			break;
		case TDStickerFormatKindUnknown:
			media.thumbnailFileId = TGMessageMediaId(thumbnailId);
			break;
	}
	media.width = @(sticker.width);
	media.height = @(sticker.height);
	media.stickerSetId = sticker.setId;
}

+ (instancetype)mediaOf:(nullable TDMessage *)message {
	TDMessageContent *content = message.content;
	TGMessageMedia *media = [[self alloc] init];
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			TGMessageMediaSetPhotoSizes(media, ((TDMessagePhoto *)content).photo.sizes);
			break;
		case TDMessageContentKindMessageChatChangePhoto:
			TGMessageMediaSetPhotoSizes(media, ((TDMessageChatChangePhoto *)content).photo.sizes);
			break;
		case TDMessageContentKindMessageVideo: {
			TDVideo *video = ((TDMessageVideo *)content).video;
			media.thumbnailFileId = TGMessageMediaId(video.thumbnail.file.identifier);
			media.fileId = TGMessageMediaId(video.video.identifier);
			media.fileName = video.fileName;
			media.mimeType = video.mimeType;
			media.width = @(video.width);
			media.height = @(video.height);
			media.duration = video.duration;
			media.mainFile = video.video;
			break;
		}
		case TDMessageContentKindMessageAnimation: {
			TDAnimation *animation = ((TDMessageAnimation *)content).animation;
			media.thumbnailFileId = TGMessageMediaId(animation.thumbnail.file.identifier);
			media.fileId = TGMessageMediaId(animation.animation.identifier);
			media.fileName = animation.fileName;
			media.mimeType = animation.mimeType;
			media.width = @(animation.width);
			media.height = @(animation.height);
			media.duration = animation.duration;
			media.mainFile = animation.animation;
			break;
		}
		case TDMessageContentKindMessageVideoNote: {
			TDVideoNote *videoNote = ((TDMessageVideoNote *)content).videoNote;
			media.thumbnailFileId = TGMessageMediaId(videoNote.thumbnail.file.identifier);
			media.fileId = TGMessageMediaId(videoNote.video.identifier);
			media.duration = videoNote.duration;
			break;
		}
		case TDMessageContentKindMessageVoiceNote: {
			TDVoiceNote *voiceNote = ((TDMessageVoiceNote *)content).voiceNote;
			media.fileId = TGMessageMediaId(voiceNote.voice.identifier);
			media.uniqueId = voiceNote.voice.remote.uniqueId;
			media.mainFile = voiceNote.voice;
			media.duration = voiceNote.duration;
			media.waveform = voiceNote.waveform ?: [NSData data];
			break;
		}
		case TDMessageContentKindMessageAudio: {
			TDAudio *audio = ((TDMessageAudio *)content).audio;
			media.fileId = TGMessageMediaId(audio.audio.identifier);
			media.uniqueId = audio.audio.remote.uniqueId;
			media.fileName = audio.fileName;
			media.mimeType = audio.mimeType;
			media.mainFile = audio.audio;
			media.duration = audio.duration;
			media.title = audio.title;
			media.performer = audio.performer;
			break;
		}
		case TDMessageContentKindMessageDocument: {
			TDDocument *document = ((TDMessageDocument *)content).document;
			media.thumbnailFileId = TGMessageMediaId(document.thumbnail.file.identifier);
			media.fileId = TGMessageMediaId(document.document.identifier);
			media.fileName = document.fileName;
			media.mimeType = document.mimeType;
			media.mainFile = document.document;
			break;
		}
		case TDMessageContentKindMessageSticker:
			TGMessageMediaSetSticker(media, ((TDMessageSticker *)content).sticker);
			break;
		case TDMessageContentKindMessageAnimatedEmoji:
			TGMessageMediaSetSticker(media, ((TDMessageAnimatedEmoji *)content).animatedEmoji.sticker);
			break;
		case TDMessageContentKindMessageDice: {
			TDDiceStickers *state = ((TDMessageDice *)content).finalState;
			if ([state isKindOfClass:TDDiceStickersRegular.class])
				TGMessageMediaSetSticker(media, ((TDDiceStickersRegular *)state).sticker);
			else if ([state isKindOfClass:TDDiceStickersSlotMachine.class])
				TGMessageMediaSetSticker(media, ((TDDiceStickersSlotMachine *)state).centerReel);
			break;
		}
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageChatSetBackground:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageWebAppDataSent:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindUnknown:
			break;
	}
	media.fileExtension = TGMessageMediaFileExtension(media.fileName, media.mimeType);
	TDFile *file = media.mainFile;
	media.fileSize = file.size > 0 ? file.size : file.expectedSize;
	media.downloadedSize = file.local.downloadedSize;
	media.isDownloaded = file.local.isDownloadingCompleted;
	media.isDownloading = file.local.isDownloadingActive;
	media.localPath = file.local.path ?: @"";
	return media;
}

@end

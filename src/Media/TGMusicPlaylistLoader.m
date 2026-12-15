#import "TGMusicPlaylistLoader.h"
#import "TGMusicPlayer.h"
#import "TGMessageService.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGUserDisplayNameStore.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

static const NSInteger kPlaylistLimit = 100;

static NSString *TGMusicSenderName(int64_t senderId, BOOL outgoing) {
	if (outgoing)
		return TGStr_DialogList_You();
	NSString *name = senderId ? [TGUserDisplayNameStore nameForUserId:senderId] : nil;
	return name.length ? name : @"";
}

static NSString *TGMusicMessageSenderName(TDMessage *message, NSString *chatTitle) {
	if (message.isOutgoing)
		return TGStr_DialogList_You();
	if ([message.senderId isKindOfClass:TDMessageSenderChat.class])
		return chatTitle.length ? chatTitle : @"";
	return TGMusicSenderName(TGMessageSenderUserId(message), NO);
}

static NSDictionary *TGMusicTrackFromTDMessage(TDMessage *message, int64_t chatId, NSString *chatTitle) {
	TDMessageContent *typed = message.content;
	BOOL voice = [typed isKindOfClass:TDMessageVoiceNote.class];
	if (!voice && ![typed isKindOfClass:TDMessageAudio.class])
		return nil;
	TGMessageMedia *media = [TGMessageMedia mediaOf:message];
	if (!media.fileId || !message.identifier)
		return nil;

	NSString *fileName = media.fileName;
	NSString *title = media.title;
	if (title.length && fileName.length &&
		([title isEqualToString:fileName] ||
			[title isEqualToString:fileName.lastPathComponent]))
		title = [fileName.lastPathComponent stringByDeletingPathExtension];
	if (!title.length)
		title = voice ? TGStr_Message_Audio()
					  : (fileName.length
								? [fileName.lastPathComponent stringByDeletingPathExtension]
								: TGStr_Attachment_Audio());

	return @{
		TGMusicTrackMessageId : @(message.identifier),
		TGMusicTrackChatId : [NSNumber numberWithLongLong:chatId],
		TGMusicTrackFileId : media.fileId,
		TGMusicTrackTitle : title,
		TGMusicTrackPerformer : media.performer,
		TGMusicTrackFileName : fileName,
		TGMusicTrackDuration : @(media.duration),
		TGMusicTrackIsVoice : [NSNumber numberWithBool:voice],
		TGMusicTrackSender : TGMusicMessageSenderName(message, chatTitle),
		TGMusicTrackDate : @(message.date),
		TGMusicTrackAlbumCoverId : @([typed isKindOfClass:TDMessageAudio.class] ? ((TDMessageAudio *)typed).audio.albumCoverThumbnail.file.identifier : 0),
		TGMusicTrackFileUniqueId : media.uniqueId ?: @"",
		TGMusicTrackAlbumCoverUniqueId : [typed isKindOfClass:TDMessageAudio.class]
			? (((TDMessageAudio *)typed).audio.albumCoverThumbnail.file.remote.uniqueId ?: @"")
			: @"",
	};
}

@implementation TGMusicPlaylistLoader

+ (NSDictionary *)trackFromMessage:(NSDictionary *)message chatId:(int64_t)chatId {
	return TGMusicTrackFromTDMessage(TGMessageModel(message), chatId, nil);
}

+ (NSDictionary *)track:(NSDictionary *)track namedInChat:(NSString *)chatTitle {
	if (![track[TGMusicTrackIsVoice] boolValue] || !chatTitle.length)
		return track;
	if ([track[TGMusicTrackSender] length])
		return track;
	NSMutableDictionary *named = [track mutableCopy];
	named[TGMusicTrackSender] = chatTitle;
	return named;
}

+ (void)loadTracksAroundMessageId:(int64_t)messageId
						   inChat:(int64_t)chatId
							voice:(BOOL)voice
						chatTitle:(NSString *)chatTitle
					requestedTrack:(NSDictionary *)requestedTrack
					   completion:(void (^)(NSArray *tracks, NSInteger index, TDError *error))completion
{
	TDSearchMessagesFilter *filter = voice ? [[TDSearchMessagesFilterVoiceNote alloc] init] : [[TDSearchMessagesFilterAudio alloc] init];
	[TGMessageService sharedMessagesInChat:chatId
								   topicId:0
									 query:@""
									filter:filter
							 fromMessageId:0
									 limit:kPlaylistLimit
								completion:^(NSArray<TDMessage *> *messages, int64_t nextFromMessageId, TDError *error) {
									(void)nextFromMessageId;
									if (error != nil) {
										completion(nil, NSNotFound, error);
										return;
									}
									if (!messages.count) {
										completion(@[], NSNotFound, nil);
										return;
									}

									NSMutableArray *tracks = [NSMutableArray arrayWithCapacity:messages.count];
									for (TDMessage *message in [messages reverseObjectEnumerator]) {
										NSDictionary *entry = TGMusicTrackFromTDMessage(message, chatId, chatTitle);
										if (!entry)
											continue;
										[tracks addObject:[self track:entry namedInChat:chatTitle]];
									}

									NSInteger found = NSNotFound;
									for (NSInteger i = 0; i < tracks.count; i++)
										if ([tracks[i][TGMusicTrackMessageId] longLongValue] == messageId)
											found = (NSInteger)i;
									if (found == NSNotFound) {
										[tracks addObject:[self track:requestedTrack namedInChat:chatTitle]];
										found = (NSInteger)tracks.count - 1;
									}

									completion(tracks, found, nil);
								}];
}

@end

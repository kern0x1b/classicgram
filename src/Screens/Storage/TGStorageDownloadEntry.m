#import "TGStorageDownloadEntry.h"
#import "TDAnimation.h"
#import "TDAudio.h"
#import "TDDocument.h"
#import "TDFile.h"
#import "TDFileDownload.h"
#import "TDLocalFile.h"
#import "TDMessage.h"
#import "TDMessageAnimation.h"
#import "TDMessageAudio.h"
#import "TDMessageContent.h"
#import "TDMessageDocument.h"
#import "TDMessagePhoto.h"
#import "TDMessageSticker.h"
#import "TDMessageVideo.h"
#import "TDMessageVideoNote.h"
#import "TDMessageVoiceNote.h"
#import "TDPhoto.h"
#import "TDPhotoSize.h"
#import "TDSticker.h"
#import "TDVideo.h"
#import "TDVideoNote.h"
#import "TDVoiceNote.h"
#import "TGStrings.h"

static NSString *TGStorageDownloadNonEmpty(NSString *text) {
	if (text.length)
		return text;
	return nil;
}

TDFile *TGStorageDownloadFileInMessage(TDMessage *message, int32_t fileId) {
	TDMessageContent *content = message.content;
	TDFile *file = nil;
	switch (content.kind) {
		case TDMessageContentKindMessageDocument:
			file = ((TDMessageDocument *)content).document.document;
			break;
		case TDMessageContentKindMessageAudio:
			file = ((TDMessageAudio *)content).audio.audio;
			break;
		case TDMessageContentKindMessageVideo:
			file = ((TDMessageVideo *)content).video.video;
			break;
		case TDMessageContentKindMessageAnimation:
			file = ((TDMessageAnimation *)content).animation.animation;
			break;
		case TDMessageContentKindMessageVoiceNote:
			file = ((TDMessageVoiceNote *)content).voiceNote.voice;
			break;
		case TDMessageContentKindMessageVideoNote:
			file = ((TDMessageVideoNote *)content).videoNote.video;
			break;
		case TDMessageContentKindMessageSticker:
			file = ((TDMessageSticker *)content).sticker.sticker;
			break;
		case TDMessageContentKindMessagePhoto:
			for (TDPhotoSize *size in ((TDMessagePhoto *)content).photo.sizes) {
				if (size.photo.identifier == fileId)
					return size.photo;
			}
			break;
		default:
			break;
	}
	return file.identifier == fileId ? file : nil;
}

NSString *TGStorageDownloadNameInMessage(TDMessage *message) {
	TDMessageContent *content = message.content;
	switch (content.kind) {
		case TDMessageContentKindMessageDocument:
			return TGStorageDownloadNonEmpty(((TDMessageDocument *)content).document.fileName);
		case TDMessageContentKindMessageAudio: {
			TDAudio *audio = ((TDMessageAudio *)content).audio;
			NSString *name = TGStorageDownloadNonEmpty(audio.fileName);
			if (name)
				return name;
			return TGStorageDownloadNonEmpty(audio.title);
		}
		case TDMessageContentKindMessageVideo:
			return TGStorageDownloadNonEmpty(((TDMessageVideo *)content).video.fileName);
		case TDMessageContentKindMessageAnimation:
			return TGStorageDownloadNonEmpty(((TDMessageAnimation *)content).animation.fileName);
		default:
			return nil;
	}
}

BOOL TGStorageDownloadsListShowsFileId(NSArray *entries, int32_t fileId) {
	if (!fileId)
		return NO;
	for (TGStorageDownloadEntry *entry in entries) {
		if (entry.fileId == fileId)
			return YES;
	}
	return NO;
}

static NSString *TGStorageDownloadKindLabelInMessage(TDMessage *message) {
	switch (message.content.kind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_VoiceMessage();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		default:
			return nil;
	}
}

@implementation TGStorageDownloadEntry

+ (instancetype)entryWithDownload:(TDFileDownload *)download {
	TGStorageDownloadEntry *entry = [[self alloc] init];
	entry->_fileId = download.fileId;
	entry->_name = TGStorageDownloadNameInMessage(download.message);
	TDFile *file = TGStorageDownloadFileInMessage(download.message, download.fileId);
	if (file) {
		if (file.size > 0)
			entry->_size = @(file.size);
		else if (file.expectedSize > 0)
			entry->_size = @(file.expectedSize);
		if (file.local)
			entry->_downloaded = @(file.local.downloadedSize);
	}
	entry->_kindLabel = TGStorageDownloadKindLabelInMessage(download.message);
	entry->_isPaused = download.isPaused;
	entry->_isComplete = download.completeDate != 0;
	return entry;
}

@end

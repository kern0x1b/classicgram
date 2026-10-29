#import "TGMediaPreviewName.h"
#import "TDLib.h"

NSString *TGMediaPreviewName(TDMessageContent *content) {
	if (content.kind == TDMessageContentKindMessageDocument) {
		NSString *fileName = ((TDMessageDocument *)content).document.fileName;
		return fileName.length ? fileName : nil;
	}
	if (content.kind == TDMessageContentKindMessageAudio) {
		TDAudio *audio = ((TDMessageAudio *)content).audio;
		NSString *title = audio.title.length ? audio.title : nil;
		NSString *performer = audio.performer.length ? audio.performer : nil;
		if (title && performer)
			return [NSString stringWithFormat:@"%@ — %@", title, performer];
		if (title)
			return title;
		if (performer)
			return performer;
		return audio.fileName.length ? audio.fileName : nil;
	}
	return nil;
}

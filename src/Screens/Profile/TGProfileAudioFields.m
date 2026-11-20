#import "TGProfileAudioFields.h"
#import "TDLib.h"
#import "TGDurationText.h"
#import "TGStrings.h"

NSString *TGProfileAudioTitle(TDAudio *audio) {
	return audio.title.length ? audio.title : audio.fileName.length ? audio.fileName : TGStr_Attachment_Audio();
}

NSString *TGProfileAudioSubtitle(TDAudio *audio) {
	NSString *performer = audio.performer.length ? audio.performer : nil;
	NSInteger duration = audio.duration;
	return performer.length
		? [NSString stringWithFormat:@"%@ · %@", performer, TGDurationText(duration)]
		: TGDurationText(duration);
}

#import "TGBubbleReuseIdentifier.h"

TGBubbleCellKind TGBubbleCellKindForMessage(NSString *kind,
	BOOL isAlbum,
	BOOL isService,
	BOOL isAnimatedSticker,
	BOOL rendersAsSticker,
	BOOL burnsOnOpening) {
	if (isAlbum)
		return TGBubbleCellKindAlbum;
	if (isService)
		return TGBubbleCellKindService;
	if ([kind isEqualToString:@"messageRichMessage"])
		return TGBubbleCellKindRichMessage;
	if ([kind isEqualToString:@"messagePoll"])
		return TGBubbleCellKindPoll;
	if ([kind isEqualToString:@"messageChecklist"])
		return TGBubbleCellKindChecklist;
	if ([kind isEqualToString:@"messageCall"] || [kind isEqualToString:@"messageGroupCall"])
		return TGBubbleCellKindCall;
	if ([kind isEqualToString:@"messageDocument"] || [kind isEqualToString:@"messageAudio"] ||
		[kind isEqualToString:@"messageContact"])
		return TGBubbleCellKindFile;
	if ([kind isEqualToString:@"messageVideoNote"])
		return burnsOnOpening ? TGBubbleCellKindText : TGBubbleCellKindVideoNote;
	if (isAnimatedSticker)
		return TGBubbleCellKindAnimatedSticker;
	if ([kind isEqualToString:@"messageSticker"])
		return TGBubbleCellKindSticker;
	if ([kind isEqualToString:@"messageAnimatedEmoji"] || [kind isEqualToString:@"messageDice"])
		return rendersAsSticker ? TGBubbleCellKindSticker : TGBubbleCellKindBareEmoji;
	if ([kind isEqualToString:@"messageVoiceNote"])
		return TGBubbleCellKindVoice;
	if ([kind isEqualToString:@"messageText"])
		return TGBubbleCellKindText;
	if ([kind isEqualToString:@"messagePhoto"] || [kind isEqualToString:@"messageVideo"] ||
		[kind isEqualToString:@"messageAnimation"])
		return burnsOnOpening ? TGBubbleCellKindText : TGBubbleCellKindPhoto;
	if ([kind isEqualToString:@"messageLocation"] || [kind isEqualToString:@"messageVenue"] ||
		[kind isEqualToString:@"messageLiveLocation"])
		return TGBubbleCellKindLocation;
	return TGBubbleCellKindText;
}

NSString *TGBubbleReuseIdentifierForCellKind(TGBubbleCellKind cellKind) {
	switch (cellKind) {
		case TGBubbleCellKindEmpty:
			return @"TGBubbleCell.Empty";
		case TGBubbleCellKindService:
			return @"TGBubbleCell.Service";
		case TGBubbleCellKindText:
			return @"TGBubbleCell.Text";
		case TGBubbleCellKindPhoto:
			return @"TGBubbleCell.Photo";
		case TGBubbleCellKindFile:
			return @"TGBubbleCell.File";
		case TGBubbleCellKindVoice:
			return @"TGBubbleCell.Voice";
		case TGBubbleCellKindSticker:
			return @"TGBubbleCell.Sticker";
		case TGBubbleCellKindAnimatedSticker:
			return @"TGBubbleCell.AnimatedSticker";
		case TGBubbleCellKindBareEmoji:
			return @"TGBubbleCell.BareEmoji";
		case TGBubbleCellKindVideoNote:
			return @"TGBubbleCell.VideoNote";
		case TGBubbleCellKindAlbum:
			return @"TGBubbleCell.Album";
		case TGBubbleCellKindPoll:
			return @"TGBubbleCell.Poll";
		case TGBubbleCellKindChecklist:
			return @"TGBubbleCell.Checklist";
		case TGBubbleCellKindCall:
			return @"TGBubbleCell.Call";
		case TGBubbleCellKindRichMessage:
			return @"TGBubbleCell.RichMessage";
		case TGBubbleCellKindLocation:
			return @"TGBubbleCell.Location";
	}
}

#import "TGBubbleReuseIdentifier.h"

TGBubbleCellKind TGBubbleCellKindForMessage(TDMessageContentKind kind,
	BOOL isAlbum,
	BOOL isService,
	BOOL isAnimatedSticker,
	BOOL rendersAsSticker,
	BOOL burnsOnOpening) {
	if (isAlbum)
		return TGBubbleCellKindAlbum;
	if (isService)
		return TGBubbleCellKindService;
	if (kind == TDMessageContentKindMessageRichMessage)
		return TGBubbleCellKindRichMessage;
	if (kind == TDMessageContentKindMessagePoll)
		return TGBubbleCellKindPoll;
	if (kind == TDMessageContentKindMessageChecklist)
		return TGBubbleCellKindChecklist;
	if (kind == TDMessageContentKindMessageCall || kind == TDMessageContentKindMessageGroupCall)
		return TGBubbleCellKindCall;
	if (kind == TDMessageContentKindMessageDocument || kind == TDMessageContentKindMessageAudio ||
		kind == TDMessageContentKindMessageContact)
		return TGBubbleCellKindFile;
	if (kind == TDMessageContentKindMessageVideoNote)
		return burnsOnOpening ? TGBubbleCellKindText : TGBubbleCellKindVideoNote;
	if (isAnimatedSticker)
		return TGBubbleCellKindAnimatedSticker;
	if (kind == TDMessageContentKindMessageSticker)
		return TGBubbleCellKindSticker;
	if (kind == TDMessageContentKindMessageAnimatedEmoji || kind == TDMessageContentKindMessageDice)
		return rendersAsSticker ? TGBubbleCellKindSticker : TGBubbleCellKindBareEmoji;
	if (kind == TDMessageContentKindMessageVoiceNote)
		return TGBubbleCellKindVoice;
	if (kind == TDMessageContentKindMessageText)
		return TGBubbleCellKindText;
	if (kind == TDMessageContentKindMessagePhoto || kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessageAnimation)
		return burnsOnOpening ? TGBubbleCellKindText : TGBubbleCellKindPhoto;
	if (kind == TDMessageContentKindMessageLocation || kind == TDMessageContentKindMessageVenue ||
		kind == TDMessageContentKindMessageLiveLocation)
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

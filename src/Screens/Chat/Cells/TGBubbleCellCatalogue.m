#import "TGBubbleCellCatalogue.h"
#import "TGServiceRowCell.h"
#import "TGEmojiLabel.h"
#import "TGTextBubbleCell.h"
#import "TGPhotoBubbleCell.h"
#import "TGFileBubbleCell.h"
#import "TGVoiceBubbleCell.h"
#import "TGStickerBubbleCell.h"
#import "TGAnimatedStickerBubbleCell.h"
#import "TGBareEmojiBubbleCell.h"
#import "TGVideoNoteBubbleCell.h"
#import "TGAlbumBubbleCell.h"
#import "TGPollBubbleCell.h"
#import "TGChecklistBubbleCell.h"
#import "TGCallBubbleCell.h"
#import "TGRichMessageBubbleCell.h"
#import "TGMapBubbleCell.h"

@implementation TGBubbleCellCatalogue

+ (Class)cellClassForKind:(TGBubbleCellKind)kind {
	switch (kind) {
		case TGBubbleCellKindEmpty:
			return nil;
		case TGBubbleCellKindService:
			return [TGServiceRowCell class];
		case TGBubbleCellKindText:
			return [TGTextBubbleCell class];
		case TGBubbleCellKindPhoto:
			return [TGPhotoBubbleCell class];
		case TGBubbleCellKindFile:
			return [TGFileBubbleCell class];
		case TGBubbleCellKindVoice:
			return [TGVoiceBubbleCell class];
		case TGBubbleCellKindSticker:
			return [TGStickerBubbleCell class];
		case TGBubbleCellKindAnimatedSticker:
			return [TGAnimatedStickerBubbleCell class];
		case TGBubbleCellKindBareEmoji:
			return [TGBareEmojiBubbleCell class];
		case TGBubbleCellKindVideoNote:
			return [TGVideoNoteBubbleCell class];
		case TGBubbleCellKindAlbum:
			return [TGAlbumBubbleCell class];
		case TGBubbleCellKindPoll:
			return [TGPollBubbleCell class];
		case TGBubbleCellKindChecklist:
			return [TGChecklistBubbleCell class];
		case TGBubbleCellKindCall:
			return [TGCallBubbleCell class];
		case TGBubbleCellKindRichMessage:
			return [TGRichMessageBubbleCell class];
		case TGBubbleCellKindLocation:
			return [TGMapBubbleCell class];
	}
}

@end

#import <Foundation/Foundation.h>
#import "TDLib.h"

typedef NS_ENUM(NSInteger, TGBubbleCellKind) {
	TGBubbleCellKindEmpty = 0,
	TGBubbleCellKindService,
	TGBubbleCellKindText,
	TGBubbleCellKindPhoto,
	TGBubbleCellKindFile,
	TGBubbleCellKindVoice,
	TGBubbleCellKindSticker,
	TGBubbleCellKindAnimatedSticker,
	TGBubbleCellKindBareEmoji,
	TGBubbleCellKindVideoNote,
	TGBubbleCellKindAlbum,
	TGBubbleCellKindPoll,
	TGBubbleCellKindChecklist,
	TGBubbleCellKindCall,
	TGBubbleCellKindRichMessage,
	TGBubbleCellKindLocation,
};

TGBubbleCellKind TGBubbleCellKindForMessage(TDMessageContentKind kind,
	BOOL isAlbum,
	BOOL isService,
	BOOL isAnimatedSticker,
	BOOL rendersAsSticker,
	BOOL burnsOnOpening);

NSString *TGBubbleReuseIdentifierForCellKind(TGBubbleCellKind cellKind);

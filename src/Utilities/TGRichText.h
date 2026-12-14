#import <UIKit/UIKit.h>

#import <CoreText/CoreText.h>

@class TGEmojiGlyphs;

extern NSString *const TGRichLinkAttribute;
extern NSString *const TGRichSpoilerAttribute;
extern NSString *const TGRichBlockAttribute;
extern NSString *const TGRichStrikeAttribute;
extern NSString *const TGRichCodeAttribute;
extern NSString *const TGRichCustomEmojiAttribute;

extern NSString *const TGRichLinkKindKey;
extern NSString *const TGRichLinkValueKey;

#import "TGRichTextPalette.h"
#import "TGRichTextLayout.h"

@class TDTextEntity;

NSAttributedString *TGRichTextBuild(NSString *text, NSArray<TDTextEntity *> *entities,
	TGRichTextPalette *palette,
	BOOL spoilersRevealed);

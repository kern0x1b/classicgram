#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TGMessageLayout.h"

UIImage *TGMessageLayoutBubbleArtwork(BOOL tall, BOOL outgoing);

@class TGMessageItem;
@class TGChatLayoutContext;

@interface TGMessageLayoutBuilder : NSObject

+ (TGMessageLayout *)layoutForItem:(TGMessageItem *)item
						   context:(TGChatLayoutContext *)context;

@end

extern const CGFloat kMessageLayoutBudgetReferenceWidth;
extern const CGFloat kMessageLayoutBudgetAtReference;
extern const CGFloat kMessageLayoutOutgoingTrim;
extern const CGFloat kMessageLayoutAvatarTrim;
extern const CGFloat kMessageLayoutPadH;
extern const CGFloat kMessageLayoutPadV;
extern const CGFloat kMessageLayoutAvatarSide;
extern const CGFloat kMessageLayoutSenderAvatarRadius;
extern const CGFloat kMessageLayoutBubbleMinW;
extern const CGFloat kMessageLayoutBubbleMinH;
extern const CGFloat kMessageLayoutBubbleMaxW;
extern const CGFloat kMessageLayoutBubbleTailOverhang;
extern const CGFloat kMessageLayoutBubbleTailCap;
extern const CGFloat kMessageLayoutForwardJumpSide;
extern const CGFloat kMessageLayoutForwardJumpGap;
extern const CGFloat kMessageLayoutDayRowHeight;
extern const CGFloat kMessageLayoutUnreadRowHeight;
extern const CGFloat kMessageLayoutSignatureHeight;
extern const CGFloat kMessageLayoutSignatureTopGap;
extern const CGFloat kMessageLayoutRetinaPixel;
extern const CGFloat kMessageLayoutCaptionMinWrapWidth;
extern const CGFloat kMessageLayoutViewsEyeWidth;
extern const CGFloat kMessageLayoutViewsEyeHeight;
extern const CGFloat kMessageLayoutViewsEyeGap;
extern const CGFloat kMessageLayoutViewsTimeGap;
extern const CGFloat kMessageLayoutStampLineHeight;
extern const CGFloat kMessageLayoutLargeEmojiBaseSize;
extern const NSUInteger kMessageLayoutLargeEmojiTextLimit;
extern const CGFloat kMessageLayoutSystemPlateHeight;
extern const CGFloat kMessageLayoutImageMax;
extern const CGFloat kMessageLayoutMapCardW;
extern const CGFloat kMessageLayoutMapCardH;
extern const CGFloat kMessageLayoutAudioPairHeight;
extern const CGFloat kMessageLayoutAudioClockGap;
extern const CGFloat kMessageLayoutAudioCoverDisc;
extern const CGFloat kMessageLayoutFileCellPairHeight;
extern const CGFloat kMessageLayoutAlbumGap;
extern const CGFloat kMessageLayoutMosaicMinTileSide;
extern const CGFloat kMessageLayoutPollRow;
extern const CGFloat kMessageLayoutChecklistRow;
extern const CGFloat kMessageLayoutChipsBubbleTopPad;
extern const CGFloat kMessageLayoutChipsBubbleBottomPad;
extern const CGFloat kMessageLayoutChipsBareTopPad;
extern const CGFloat kMessageLayoutChipsBareBottomPad;

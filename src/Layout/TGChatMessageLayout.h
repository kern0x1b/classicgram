#import <UIKit/UIKit.h>

typedef struct {
	CGFloat height;
	CGRect bubbleFrame;
} TGChatMessageLayout;

TGChatMessageLayout TGChatMessageLayoutMakeGeneric(CGSize bodySize,
	CGSize pictureSize,
	CGFloat gapUnderMedia,
	CGFloat senderHeight,
	CGFloat mediaTopPad,
	CGFloat mediaBottomPad,
	CGFloat decorationHeight,
	CGFloat minHeight,
	CGFloat bubbleWidth,
	CGFloat avatarShift,
	CGFloat tableWidth,
	BOOL outgoing);

CGFloat TGChatMessageLayoutVoiceHeight(CGFloat senderHeight,
	CGFloat forwarded,
	CGFloat reactionsBlockHeight,
	CGFloat transcriptHeight);

CGRect TGChatMessageLayoutMakeCenteredDiscFrame(CGFloat pictureX,
	CGFloat pictureY,
	CGFloat pictureWidth,
	CGFloat pictureHeight,
	CGFloat discSide);


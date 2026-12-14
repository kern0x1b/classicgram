#import <UIKit/UIKit.h>

typedef struct {
	CGRect plate;
	CGRect input;
	CGRect placeholder;
} TGChatComposerTextFrames;

TGChatComposerTextFrames TGChatComposerTextFramesMake(CGFloat barWidth, CGFloat textHeight,
	CGFloat placeholderHeight, CGFloat retinaPixel);

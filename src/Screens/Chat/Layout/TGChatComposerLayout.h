#import <UIKit/UIKit.h>

extern const CGFloat kInputHeight;

typedef struct {
	CGRect plate;
	CGRect input;
	CGRect placeholder;
} TGChatComposerTextFrames;

typedef struct {
	CGFloat boundsHeight;
	CGFloat barWidth;
	CGFloat barHeight;
	CGFloat shadowHeight;
	CGFloat retinaPixel;
} TGChatComposerBarInputs;

typedef struct {
	CGRect container;
	CGRect background;
	CGRect shadow;
	CGRect hairline;
	CGRect fieldArt;
	CGRect attach;
	CGRect send;
	CGRect sticker;
} TGChatComposerBarFrames;

TGChatComposerTextFrames TGChatComposerTextFramesMake(CGFloat barWidth, CGFloat textHeight,
	CGFloat placeholderHeight, CGFloat retinaPixel);

TGChatComposerBarFrames TGChatComposerBarFramesMake(TGChatComposerBarInputs inputs);

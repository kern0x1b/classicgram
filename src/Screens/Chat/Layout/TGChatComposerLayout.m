#import "TGChatComposerLayout.h"

static const CGFloat kTGComposerTop = 4.0f;
static const CGFloat kTGComposerPlateX = 40.0f;
static const CGFloat kTGComposerPlateRightInset = 106.0f;
static const CGFloat kTGComposerInputX = 41.0f;
static const CGFloat kTGComposerInputRightInset = 142.0f;
static const CGFloat kTGComposerPlaceholderX = 49.0f;
static const CGFloat kTGComposerPlaceholderRightInset = 158.0f;

TGChatComposerTextFrames TGChatComposerTextFramesMake(CGFloat barWidth, CGFloat textHeight,
	CGFloat placeholderHeight, CGFloat retinaPixel) {
	CGFloat top = kTGComposerTop - retinaPixel;
	TGChatComposerTextFrames frames;
	frames.plate = CGRectMake(kTGComposerPlateX, top, barWidth - kTGComposerPlateRightInset, textHeight);
	frames.input = CGRectMake(kTGComposerInputX, top, barWidth - kTGComposerInputRightInset, textHeight);
	frames.placeholder = CGRectMake(kTGComposerPlaceholderX, top,
		barWidth - kTGComposerPlaceholderRightInset, placeholderHeight);
	return frames;
}

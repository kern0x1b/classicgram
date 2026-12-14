#import "TGChatComposerLayout.h"

const CGFloat kInputHeight = 43.0f;

static const CGFloat kTGComposerTop = 4.0f;
static const CGFloat kTGComposerPlateX = 40.0f;
static const CGFloat kTGComposerPlateRightInset = 106.0f;
static const CGFloat kTGComposerInputX = 41.0f;
static const CGFloat kTGComposerInputRightInset = 142.0f;
static const CGFloat kTGComposerPlaceholderX = 49.0f;
static const CGFloat kTGComposerPlaceholderRightInset = 158.0f;
static const CGFloat kTGComposerAttachWidth = 41.0f;
static const CGFloat kTGComposerSendWidth = 62.0f;
static const CGFloat kTGComposerSendHeight = 29.0f;
static const CGFloat kTGComposerSendTop = 7.0f;
static const CGFloat kTGComposerSendRightInset = 5.0f;
static const CGFloat kTGComposerStickerWidth = 39.0f;
static const CGFloat kTGComposerStickerRightInset = 109.0f;
static const CGFloat kTGComposerHairlineHeight = 1.0f;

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

TGChatComposerBarFrames TGChatComposerBarFramesMake(TGChatComposerBarInputs inputs) {
	CGFloat width = inputs.barWidth;
	CGFloat height = inputs.barHeight;
	CGFloat sendY = kTGComposerSendTop + inputs.retinaPixel;

	TGChatComposerBarFrames frames;
	frames.container = CGRectMake(0, inputs.boundsHeight - height, width, height);
	frames.background = CGRectMake(0, 0, width, height);
	frames.shadow = CGRectMake(0, -inputs.shadowHeight, width, inputs.shadowHeight);
	frames.hairline = CGRectMake(0, 0, width, kTGComposerHairlineHeight);
	frames.fieldArt = CGRectMake(0, 0, width, height);
	frames.attach = CGRectMake(0, 0, kTGComposerAttachWidth, height);
	frames.send = CGRectMake(width - kTGComposerSendWidth - kTGComposerSendRightInset, sendY,
		kTGComposerSendWidth, kTGComposerSendHeight);
	frames.sticker = CGRectMake(width - kTGComposerStickerRightInset, 0, kTGComposerStickerWidth, height);
	return frames;
}

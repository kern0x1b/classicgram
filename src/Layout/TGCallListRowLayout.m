#import "TGCallListRowLayout.h"

const CGFloat kCallAvatarSide = 40.0f;

static const CGFloat kCallTextLeft = 54.0f;
static const CGFloat kCallRightPadding = 6.0f;
static const CGFloat kCallArrowSide = 14.0f;

TGCallListRowFrames TGCallListRowLayoutMake(TGCallListRowInputs inputs, TGCallListTextMeasure measure) {
	TGCallListRowFrames frames;
	CGFloat viewWidth = inputs.viewSize.width;
	CGFloat nameHeight = inputs.nameLineHeight;
	CGFloat subtitleHeight = inputs.subtitleLineHeight;
	CGFloat topY = (CGFloat)(int)((inputs.viewSize.height - nameHeight - subtitleHeight - 1) / 2);

	CGFloat rightEdge = viewWidth - kCallRightPadding;
	CGFloat dateWidth = 0;
	if (inputs.hasDate) {
		dateWidth = inputs.dateTextWidth;
		if (dateWidth > viewWidth / 3)
			dateWidth = (CGFloat)(int)(viewWidth / 3);
	}
	CGFloat dateY = topY + inputs.nameAscender - inputs.dateAscender;
	frames.dateFrame = CGRectMake(rightEdge - dateWidth, dateY, dateWidth, inputs.dateLineHeight);

	CGFloat nameRight = rightEdge - (dateWidth > 0 ? dateWidth + 6 : 0);
	CGFloat nameWidth = nameRight - kCallTextLeft;
	if (nameWidth < 10)
		nameWidth = 10;

	CGFloat countWidth = 0;
	if (inputs.hasCount) {
		countWidth = inputs.countTextWidth + 4;
		if (countWidth > nameWidth - 20)
			countWidth = nameWidth - 20;
		if (countWidth < 0)
			countWidth = 0;
	}

	CGFloat measuredName = measure(inputs.nameText, inputs.nameFont,
		CGSizeMake(10000, nameHeight), NSLineBreakByWordWrapping, 1).width;
	CGFloat shownName = MIN(measuredName, nameWidth - countWidth);
	if (shownName < 0)
		shownName = 0;
	frames.nameFrame = CGRectMake(kCallTextLeft, topY, shownName, nameHeight);
	frames.countFrame = countWidth > 0
		? CGRectMake(kCallTextLeft + shownName + 4, topY, countWidth, nameHeight)
		: CGRectZero;

	CGFloat subtitleY = topY + nameHeight + 1;
	CGFloat subtitleX = kCallTextLeft;
	if (inputs.hasArrow) {
		frames.arrowFrame = CGRectMake(kCallTextLeft,
			(CGFloat)(int)(subtitleY + (subtitleHeight - kCallArrowSide) / 2),
			kCallArrowSide, kCallArrowSide);
		subtitleX = kCallTextLeft + kCallArrowSide + 3;
	} else {
		frames.arrowFrame = CGRectZero;
	}

	CGFloat subtitleWidth = rightEdge - subtitleX;
	if (subtitleWidth < 10)
		subtitleWidth = 10;
	frames.subtitleFrame = CGRectMake(subtitleX, subtitleY, subtitleWidth, subtitleHeight);

	return frames;
}

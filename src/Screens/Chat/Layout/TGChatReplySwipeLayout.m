#import "TGChatReplySwipeLayout.h"

const CGFloat TGChatReplySwipeIconSide = 33.0f;

static const CGFloat kTGChatReplySwipeIncomingTrigger = 45.0f;
static const CGFloat kTGChatReplySwipeOutgoingTrigger = 60.0f;
static const CGFloat kTGChatReplySwipeIncomingInset = -24.0f;
static const CGFloat kTGChatReplySwipeOutgoingInset = 10.0f;
static const CGFloat kTGChatReplySwipeBandRange = 100.0f;
static const CGFloat kTGChatReplySwipeBandCoefficient = 0.4f;
static const CGFloat kTGChatReplySwipeMaxOffset = 180.0f;

static CGFloat TGChatReplySwipeBandedOffset(CGFloat offset, CGFloat bandingStart) {
	if (offset < bandingStart)
		return offset;
	CGFloat banded = offset - bandingStart;
	CGFloat eased = 1.0f - (1.0f / ((banded * kTGChatReplySwipeBandCoefficient / kTGChatReplySwipeBandRange) + 1.0f));
	return bandingStart + eased * kTGChatReplySwipeBandRange;
}

CGRect TGChatReplySwipeIconFrame(void) {
	return CGRectMake(0, 0, TGChatReplySwipeIconSide, TGChatReplySwipeIconSide);
}

CGPoint TGChatReplySwipeArrowCentre(CGRect cellBox, CGFloat arrowInset) {
	return CGPointMake(cellBox.size.width + arrowInset + TGChatReplySwipeIconSide / 2.0f,
		(cellBox.size.height + cellBox.origin.y) / 2.0f);
}

CGFloat TGChatReplySwipeArrowInset(BOOL outgoing) {
	return outgoing ? kTGChatReplySwipeOutgoingInset : kTGChatReplySwipeIncomingInset;
}

CGFloat TGChatReplySwipeTrigger(BOOL outgoing) {
	return outgoing ? kTGChatReplySwipeOutgoingTrigger : kTGChatReplySwipeIncomingTrigger;
}

CGFloat TGChatReplySwipeOffset(CGFloat dragged, CGFloat trigger) {
	return MIN(kTGChatReplySwipeMaxOffset, TGChatReplySwipeBandedOffset(dragged, trigger));
}

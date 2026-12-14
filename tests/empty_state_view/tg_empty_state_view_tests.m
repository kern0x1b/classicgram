#import "tg_empty_state_view_tests.h"
#import "../../src/Views/TGEmptyStateView.h"

static const CGFloat kTestInset = 24.0f;
static const CGFloat kTestTextGap = 8.0f;
static const CGFloat kTestButtonGap = 18.0f;
static const CGFloat kTestButtonHeight = 38.0f;
static const CGFloat kTestButtonPadding = 32.0f;
static const CGFloat kTestBoundsWidth = 280.0f;
static const CGFloat kTestBoundsHeight = 480.0f;

static TGEmptyStateView *TGEmptyStateViewTestView(void) {
	return [[TGEmptyStateView alloc] initWithFrame:CGRectZero];
}

static CGFloat TGEmptyStateViewTestHeight(TGEmptyStateView *view) {
	[view centerInBounds:CGRectMake(0, 0, 320, kTestBoundsHeight) width:kTestBoundsWidth];
	return view.frame.size.height;
}

static void TGEmptyStateViewTestLayOut(TGEmptyStateView *view) {
	view.bounds = CGRectMake(0, 0, kTestBoundsWidth, kTestBoundsHeight);
	[view layoutSubviews];
}

TGTestOutcome TGEmptyStateViewTestNothingSetTakesNoHeightAndHidesEveryPart(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmptyStateView *view = TGEmptyStateViewTestView();
	TGEmptyStateViewTestLayOut(view);

	TGTestExpectEqualDouble(&outcome, TGEmptyStateViewTestHeight(view), 0, 0.001,
			"a view with no icon, title, body or button must take no height");
	TGTestExpectTrue(&outcome, view.iconView.hidden && view.titleLabel.hidden &&
			view.bodyLabel.hidden && view.actionButton.hidden,
			"every part of an empty view must be hidden, so none of them paints an empty box");

	return outcome;
}

TGTestOutcome TGEmptyStateViewTestTitleOnlyIsOneTitleLine(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmptyStateView *view = TGEmptyStateViewTestView();
	view.titleLabel.text = @"No chats here";
	TGEmptyStateViewTestLayOut(view);

	TGTestExpectEqualDouble(&outcome, TGEmptyStateViewTestHeight(view), view.titleLabel.font.lineHeight, 0.001,
			"a title alone must take exactly one line of the title font");
	TGTestExpectTrue(&outcome, !view.titleLabel.hidden && view.bodyLabel.hidden && view.actionButton.hidden,
			"only the title that was set is shown");

	return outcome;
}

TGTestOutcome TGEmptyStateViewTestBodyAddsItsGapAndLine(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmptyStateView *view = TGEmptyStateViewTestView();
	view.titleLabel.text = @"No chats here";
	view.bodyLabel.text = @"Start a conversation to see it here.";
	TGEmptyStateViewTestLayOut(view);

	CGFloat expected = view.titleLabel.font.lineHeight + kTestTextGap + view.bodyLabel.font.lineHeight;
	TGTestExpectEqualDouble(&outcome, TGEmptyStateViewTestHeight(view), expected, 0.001,
			"a body adds the text gap and one body line below the title");
	TGTestExpectTrue(&outcome, !view.bodyLabel.hidden,
			"a body that was set is shown");

	return outcome;
}

TGTestOutcome TGEmptyStateViewTestButtonAddsItsGapAndFixedHeight(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmptyStateView *view = TGEmptyStateViewTestView();
	view.titleLabel.text = @"No chats here";
	[view.actionButton setTitle:@"Find people" forState:UIControlStateNormal];
	TGEmptyStateViewTestLayOut(view);

	CGFloat expected = view.titleLabel.font.lineHeight + kTestButtonGap + kTestButtonHeight;
	TGTestExpectEqualDouble(&outcome, TGEmptyStateViewTestHeight(view), expected, 0.001,
			"a button adds the button gap and its fixed height below the title");
	TGTestExpectTrue(&outcome, !view.actionButton.hidden,
			"a button that has a title is shown");

	return outcome;
}

TGTestOutcome TGEmptyStateViewTestFullStackIsStackedInOrder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmptyStateView *view = TGEmptyStateViewTestView();
	view.titleLabel.text = @"No chats here";
	view.bodyLabel.text = @"Start a conversation to see it here.";
	[view.actionButton setTitle:@"Find people" forState:UIControlStateNormal];

	CGFloat titleHeight = view.titleLabel.font.lineHeight;
	CGFloat bodyHeight = view.bodyLabel.font.lineHeight;
	CGFloat height = TGEmptyStateViewTestHeight(view);
	TGTestExpectEqualDouble(&outcome, height,
			titleHeight + kTestTextGap + bodyHeight + kTestButtonGap + kTestButtonHeight, 0.001,
			"title, body and button together add both gaps and the button height");

	TGEmptyStateViewTestLayOut(view);
	CGFloat top = floor((kTestBoundsHeight - height) / 2);
	TGTestExpectEqualDouble(&outcome, view.titleLabel.frame.origin.y, top, 0.001,
			"the title starts at the top of the centred stack");
	TGTestExpectEqualDouble(&outcome, view.bodyLabel.frame.origin.y,
			top + titleHeight + kTestTextGap, 0.001,
			"the body starts one text gap below the title");
	TGTestExpectEqualDouble(&outcome, view.actionButton.frame.origin.y,
			top + titleHeight + kTestTextGap + bodyHeight + kTestButtonGap, 0.001,
			"the button starts one button gap below the body");
	TGTestExpectEqualDouble(&outcome, view.actionButton.frame.size.height, kTestButtonHeight, 0.001,
			"the button keeps its fixed height");

	return outcome;
}

TGTestOutcome TGEmptyStateViewTestCenteringPlacesTheViewInTheMiddle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmptyStateView *view = TGEmptyStateViewTestView();
	view.titleLabel.text = @"No chats here";
	view.bodyLabel.text = @"Start a conversation to see it here.";
	CGFloat height = view.titleLabel.font.lineHeight + kTestTextGap + view.bodyLabel.font.lineHeight;

	[view centerInBounds:CGRectMake(10, 20, 320, kTestBoundsHeight) width:kTestBoundsWidth];

	TGTestExpectEqualDouble(&outcome, view.frame.origin.x, 10 + floor((320 - kTestBoundsWidth) / 2), 0.001,
			"the view is centred horizontally inside the bounds it is given");
	TGTestExpectEqualDouble(&outcome, view.frame.size.width, kTestBoundsWidth, 0.001,
			"the view takes the width it is given, not the bounds width");
	TGTestExpectEqualDouble(&outcome, view.frame.origin.y, 20 + floor((kTestBoundsHeight - height) / 2), 0.001,
			"the view is centred vertically inside the bounds it is given, offset by their origin");

	return outcome;
}

TGTestOutcome TGEmptyStateViewTestTextIsInsetAndButtonCapsAtTextWidth(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmptyStateView *view = TGEmptyStateViewTestView();
	view.titleLabel.text = @"No chats here";
	[view.actionButton setTitle:[@"Find people" stringByPaddingToLength:400 withString:@" " startingAtIndex:0]
					   forState:UIControlStateNormal];
	TGEmptyStateViewTestLayOut(view);

	CGFloat textWidth = kTestBoundsWidth - 2 * kTestInset;
	TGTestExpectEqualDouble(&outcome, view.titleLabel.frame.origin.x, kTestInset, 0.001,
			"the title is inset from the left edge");
	TGTestExpectEqualDouble(&outcome, view.titleLabel.frame.size.width, textWidth, 0.001,
			"the title spans the text width between the insets");
	TGTestExpectEqualDouble(&outcome, view.actionButton.frame.size.width, textWidth, 0.001,
			"a button whose text is wider than the text width is capped at that width");

	return outcome;
}

TGTestOutcome TGEmptyStateViewTestButtonWidthFollowsItsTextPlusPadding(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmptyStateView *view = TGEmptyStateViewTestView();
	[view.actionButton setTitle:@"OK" forState:UIControlStateNormal];
	TGEmptyStateViewTestLayOut(view);

	CGFloat textWidth = kTestBoundsWidth - 2 * kTestInset;
	CGFloat fits = [view.actionButton.titleLabel sizeThatFits:CGSizeMake(textWidth, kTestButtonHeight)].width;
	TGTestExpectEqualDouble(&outcome, view.actionButton.frame.size.width, fits + kTestButtonPadding, 0.001,
			"a short button is its text width plus the button padding, not stretched to the text width");
	TGTestExpectEqualDouble(&outcome, view.actionButton.frame.origin.x,
			floor((kTestBoundsWidth - (fits + kTestButtonPadding)) / 2), 0.001,
			"a short button is centred horizontally");

	return outcome;
}

#import "TGCallRatingView.h"

#import "TGCallButton.h"
#import "TGCallProblem.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTextFieldStyle.h"

static const TGCallProblemKind kProblemKinds[] = {
	TGCallProblemKindEcho, TGCallProblemKindNoise, TGCallProblemKindInterruptions,
	TGCallProblemKindDistortedSpeech, TGCallProblemKindSilentRemote, TGCallProblemKindDropped
};
static const NSInteger kProblemCount = 6;
static const NSInteger kStarCount = 5;

static const CGFloat kSidePadding = 9.0f;
static const CGFloat kStarsWidth = 246.0f;
static const CGFloat kStarsHeight = 38.0f;
static const CGFloat kStarsTop = 46.0f;
static const CGFloat kStarsSpacing = 42.0f;
static const CGFloat kStarsInset = 18.0f;
static const CGFloat kChipHeight = 43.0f;
static const CGFloat kChipRow = 45.0f;
static const CGFloat kChipGap = 10.0f;
static const CGFloat kChipsTopGap = 8.0f;
static const CGFloat kCommentPlateGap = 4.0f;
static const CGFloat kCommentInset = 20.0f;
static const CGFloat kCommentFieldInset = 9.0f;
static const CGFloat kCommentFieldTop = 10.0f;
static const CGFloat kCommentFieldHeight = 22.0f;
static const CGFloat kBottomInset = 20.0f;
static const CGFloat kActionHeight = 43.0f;
static const CGFloat kActionGap = 10.0f;

@interface TGCallRatingView ()

@property (nonatomic, assign) NSInteger stars;
@property (nonatomic, strong) NSMutableArray *starButtons;
@property (nonatomic, strong) NSMutableArray *problemButtons;
@property (nonatomic, strong) UIImageView *commentBackgroundView;
@property (nonatomic, strong) UITextField *commentField;
@property (nonatomic, strong) UIButton *laterButton;
@property (nonatomic, strong) UIButton *sendButton;

@end

@implementation TGCallRatingView

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self == nil)
		return nil;
	self.backgroundColor = [UIColor clearColor];
	[self buildTitle];
	[self buildStars];
	[self buildProblems];
	[self buildComment];
	[self buildActions];
	return self;
}

- (void)buildTitle {
	CGFloat width = self.bounds.size.width;
	UIColor *chromeShadow = [UIColor colorWithRed:0x32 / 255.0f green:0x3c / 255.0f
											 blue:0x4a / 255.0f
											alpha:1.0f];
	UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(kSidePadding, 0, width - kSidePadding * 2, 40)];
	title.numberOfLines = 2;
	title.text = TGStr_Calls_RatingTitle();
	title.font = [UIFont boldSystemFontOfSize:17];
	title.textColor = [UIColor whiteColor];
	title.shadowColor = chromeShadow;
	title.shadowOffset = CGSizeMake(0, 1);
	title.textAlignment = NSTextAlignmentCenter;
	title.backgroundColor = [UIColor clearColor];
	[self addSubview:title];
}

- (void)buildStars {
	CGFloat width = self.bounds.size.width;
	self.starButtons = [NSMutableArray array];
	CGFloat starsX = (CGFloat)(int)((width - kStarsWidth) / 2);
	UIView *starsStrip = [[UIView alloc] initWithFrame:
			CGRectMake(starsX, kStarsTop, kStarsWidth, kStarsHeight)];
	starsStrip.backgroundColor = [UIColor clearColor];
	[starsStrip addGestureRecognizer:[[UIPanGestureRecognizer alloc]
										 initWithTarget:self
												 action:@selector(handleStarPan:)]];
	[self addSubview:starsStrip];
	for (NSInteger i = 0; i < kStarCount; i++) {
		UIButton *star = [UIButton buttonWithType:UIButtonTypeCustom];
		star.frame = CGRectMake(kStarsInset + kStarsSpacing * i, 0, kStarsSpacing, kStarsHeight);
		star.tag = i + 1;
		star.exclusiveTouch = YES;
		star.adjustsImageWhenHighlighted = NO;
		star.backgroundColor = [UIColor clearColor];
		star.titleLabel.font = [UIFont systemFontOfSize:30];
		[star setTitle:@"☆" forState:UIControlStateNormal];
		star.accessibilityLabel = TGStr_Call_RatingStars(star.tag);
		[star setTitleColor:[UIColor colorWithWhite:1.0f alpha:0.6f] forState:UIControlStateNormal];
		[star addTarget:self action:@selector(starPressed:)
			forControlEvents:UIControlEventTouchUpInside];
		[starsStrip addSubview:star];
		[self.starButtons addObject:star];
	}
}

- (void)buildProblems {
	CGFloat width = self.bounds.size.width;
	CGFloat y = kStarsTop + kStarsHeight + kChipsTopGap;
	self.problemButtons = [NSMutableArray array];
	NSArray *titles = [NSArray arrayWithObjects:
			TGStr_CallFeedback_ReasonEcho(),
		TGStr_CallFeedback_ReasonNoise(),
		TGStr_CallFeedback_ReasonInterruption(),
		TGStr_CallFeedback_ReasonDistortedSpeech(),
		TGStr_CallFeedback_ReasonSilentRemote(),
		TGStr_CallFeedback_ReasonDropped(), nil];
	CGFloat cellWidth = (CGFloat)(int)((width - kSidePadding * 2 - kChipGap) / 2);
	for (NSInteger i = 0; i < kProblemCount; i++) {
		CGFloat px = (i % 2 == 0) ? kSidePadding : (width - kSidePadding - cellWidth);
		CGFloat py = y + (CGFloat)(int)(i / 2) * kChipRow;
		UIButton *chip = [self addButtonWithTitle:[titles objectAtIndex:i]
											asset:@"GroupedActionButton"
											frame:CGRectMake(px, py, cellWidth, kChipHeight)
										   action:@selector(problemPressed:)];
		chip.tag = i;
		chip.titleLabel.font = [UIFont boldSystemFontOfSize:14];
		chip.hidden = YES;
		[self.problemButtons addObject:chip];
	}
}

- (void)buildComment {
	CGFloat width = self.bounds.size.width;
	CGFloat plateY = kStarsTop + kStarsHeight + kChipsTopGap + 3 * kChipRow + kCommentPlateGap;
	CGRect plateFrame = CGRectMake(kSidePadding, plateY, width - kSidePadding * 2, kActionHeight);
	UIImage *rawInput = [UIImage imageNamed:@"LoginInput.png"];
	self.commentBackgroundView = [[UIImageView alloc] initWithImage:
			[rawInput stretchableImageWithLeftCapWidth:(NSInteger)(rawInput.size.width / 2)
										  topCapHeight:0]];
	self.commentBackgroundView.frame = plateFrame;
	self.commentBackgroundView.hidden = YES;
	[self addSubview:self.commentBackgroundView];

	self.commentField = [[UITextField alloc] initWithFrame:
			CGRectMake(plateFrame.origin.x + kCommentFieldInset, plateFrame.origin.y + kCommentFieldTop,
				plateFrame.size.width - kCommentInset, kCommentFieldHeight)];
	self.commentField.borderStyle = UITextBorderStyleNone;
	self.commentField.backgroundColor = [UIColor colorWithWhite:0xf5 / 255.0f alpha:1.0f];
	self.commentField.font = [UIFont systemFontOfSize:16];
	self.commentField.placeholder = TGStr_Calls_RatingFeedback();
	self.commentField.returnKeyType = UIReturnKeyDone;
	self.commentField.autocorrectionType = UITextAutocorrectionTypeDefault;
	self.commentField.clearButtonMode = UITextFieldViewModeWhileEditing;
	TGStyleTextField(self.commentField);
	self.commentField.delegate = self;
	self.commentField.hidden = YES;
	[self addSubview:self.commentField];
}

- (void)buildActions {
	CGFloat width = self.bounds.size.width;
	CGFloat baseline = self.bounds.size.height - kBottomInset;
	CGFloat buttonWidth = (CGFloat)(int)((width - kSidePadding * 2 - kActionGap) / 2);
	CGRect laterFrame = CGRectMake(kSidePadding, baseline - kActionHeight, buttonWidth, kActionHeight);
	CGRect sendFrame = CGRectMake(width - kSidePadding - buttonWidth, baseline - kActionHeight, buttonWidth, kActionHeight);
	self.laterButton = [self addButtonWithTitle:TGStr_Common_NotNow()
										  asset:@"GroupedActionButton"
										  frame:laterFrame
										 action:@selector(skipPressed)];
	self.sendButton = [self addButtonWithTitle:TGStr_CallFeedback_Send()
										 asset:@"GroupedActionButtonGreen"
										 frame:sendFrame
										action:@selector(sendPressed)];
	self.sendButton.enabled = NO;
	self.sendButton.alpha = 0.7f;
}

- (UIButton *)addButtonWithTitle:(NSString *)title asset:(NSString *)asset
						   frame:(CGRect)frame
						  action:(SEL)action {
	UIButton *button = [TGCallButton buttonWithTitle:title asset:asset frame:frame target:self action:action];
	[self addSubview:button];
	return button;
}

- (void)starPressed:(UIButton *)sender {
	self.stars = sender.tag;
	for (UIButton *star in self.starButtons) {
		BOOL on = star.tag <= self.stars;
		[star setTitle:(on ? @"★" : @"☆") forState:UIControlStateNormal];
		star.accessibilityValue = on ? TGStr_Call_RatingStarSelected() : nil;
		[star setTitleColor:(on ? [UIColor whiteColor] : [UIColor colorWithWhite:1.0f alpha:0.6f])
				   forState:UIControlStateNormal];
	}

	BOOL detail = (self.stars > 0 && self.stars < kStarCount);
	if (!detail) {
		[self.commentField resignFirstResponder];
		for (UIButton *chip in self.problemButtons)
			[self setChip:chip selected:NO];
	}
	for (UIButton *chip in self.problemButtons)
		chip.hidden = !detail;
	self.commentField.hidden = !detail;
	self.commentBackgroundView.hidden = !detail;

	self.commentField.placeholder = (self.stars > 0 && self.stars < 4)
		? TGStr_Call_ReportPlaceholder()
		: TGStr_Calls_RatingFeedback();

	self.sendButton.enabled = (self.stars > 0);
	self.sendButton.alpha = (self.stars > 0) ? 1.0f : 0.7f;
}

- (void)handleStarPan:(UIPanGestureRecognizer *)recognizer {
	if (recognizer.state != UIGestureRecognizerStateChanged)
		return;
	CGPoint location = [recognizer locationInView:recognizer.view];
	location.x = MAX(0.0f, MIN(recognizer.view.frame.size.width, location.x));
	location.y = 0;
	for (UIButton *star in self.starButtons) {
		CGPoint inStar = [recognizer.view convertPoint:location toView:star];
		if ([star pointInside:inStar withEvent:nil])
			[self starPressed:star];
	}
}

- (void)setChip:(UIButton *)chip selected:(BOOL)selected {
	chip.selected = selected;
}

- (void)problemPressed:(UIButton *)sender {
	[self setChip:sender selected:!sender.selected];
}

- (void)sendPressed {
	if (self.stars <= 0)
		return;
	[self.commentField resignFirstResponder];
	self.sendButton.enabled = NO;
	self.laterButton.enabled = NO;
	[self.delegate ratingViewDidSubmit:self];
}

- (void)skipPressed {
	[self.commentField resignFirstResponder];
	[self.delegate ratingViewDidSkip:self];
}

- (NSArray *)selectedProblems {
	NSMutableArray *problems = [NSMutableArray array];
	for (UIButton *chip in self.problemButtons) {
		if (chip.selected && (NSUInteger)chip.tag < (NSUInteger)kProblemCount)
			[problems addObject:@(kProblemKinds[chip.tag])];
	}
	return problems;
}

- (NSString *)comment {
	return [self.commentField.text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (CGFloat)commentBottom {
	return self.frame.origin.y + CGRectGetMaxY(self.commentBackgroundView.frame);
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	[textField resignFirstResponder];
	return NO;
}

- (void)textFieldDidBeginEditing:(UITextField *)textField {
	[self.delegate ratingView:self commentEditingDidChange:YES];
}

- (void)textFieldDidEndEditing:(UITextField *)textField {
	[self.delegate ratingView:self commentEditingDidChange:NO];
}

@end

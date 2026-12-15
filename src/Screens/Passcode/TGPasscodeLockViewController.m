#import "TGPasscodeLockViewController.h"
#import "TGPasscodeKeyButton.h"
#import "TGPasscodeArtwork.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGDevice.h"

static const NSUInteger kPasscodeSimpleLength = 4;
static const NSTimeInterval kPasscodeLockoutTickInterval = 1.0;
static const NSTimeInterval kPasscodeSubmitDelay = 0.06;
static const NSTimeInterval kPasscodeShakeHalfDuration = 0.05;
static const NSInteger kPasscodeShakeRepeatCount = 3;
static const CGFloat kPasscodeShakeOffset = 4.0f;

@interface TGPasscodeLockViewController ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *dotsView;
@property (nonatomic, strong) NSArray *dots;
@property (nonatomic, strong) NSArray *keys;
@property (nonatomic, strong) UIButton *deleteButton;
@property (nonatomic, strong) UITextField *field;
@property (nonatomic, strong) NSMutableString *entry;
@property (nonatomic, strong) NSTimer *lockoutTimer;
@end

@implementation TGPasscodeLockViewController

- (void)loadView {
	UIView *root = [[UIView alloc] initWithFrame:[UIScreen mainScreen].bounds];
	root.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	UIImage *linen = [UIImage imageNamed:@"DarkLinen.png"];
	root.backgroundColor = linen ? [UIColor colorWithPatternImage:linen]
								 : [UIColor colorWithWhite:0.12f alpha:1.0f];
	self.view = root;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.entry = [NSMutableString string];

	self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.titleLabel.backgroundColor = [UIColor clearColor];
	self.titleLabel.textColor = [UIColor whiteColor];
	self.titleLabel.font = [UIFont boldSystemFontOfSize:17];
	self.titleLabel.textAlignment = NSTextAlignmentCenter;
	self.titleLabel.shadowColor = [UIColor colorWithWhite:0.0f alpha:0.55f];
	self.titleLabel.shadowOffset = CGSizeMake(0, -1);
	self.titleLabel.text = TGStr_EnterPasscode_EnterPasscode();
	[self.view addSubview:self.titleLabel];

	if (self.simple)
		[self buildKeypad];
	else
		[self buildField];
}

- (void)buildKeypad {
	self.dotsView = [[UIView alloc] initWithFrame:CGRectZero];
	self.dotsView.backgroundColor = [UIColor clearColor];
	[self.view addSubview:self.dotsView];

	NSMutableArray *dots = [NSMutableArray array];
	for (NSInteger i = 0; i < kPasscodeSimpleLength; i++) {
		UIImageView *dot = [[UIImageView alloc] initWithFrame:CGRectZero];
		[self.dotsView addSubview:dot];
		[dots addObject:dot];
	}
	self.dots = dots;

	NSArray *digits = @[ @"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8", @"9", @"0" ];
	NSArray *letters = @[ @"", @"A B C", @"D E F", @"G H I", @"J K L", @"M N O",
		@"P Q R S", @"T U V", @"W X Y Z", @"" ];
	NSMutableArray *keys = [NSMutableArray array];
	for (NSInteger i = 0; i < digits.count; i++) {
		TGPasscodeKeyButton *key = [TGPasscodeKeyButton buttonWithType:UIButtonTypeCustom];
		key.digit = digits[i];
		key.letters = letters[i];
		key.exclusiveTouch = YES;
		key.tag = (NSInteger)i;
		[key addTarget:self action:@selector(keyPressed:)
			forControlEvents:UIControlEventTouchUpInside];
		[self.view addSubview:key];
		[keys addObject:key];
	}
	self.keys = keys;

	self.deleteButton = [UIButton buttonWithType:UIButtonTypeCustom];
	[self.deleteButton setTitle:TGStr_Common_Delete() forState:UIControlStateNormal];
	[self.deleteButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
	[self.deleteButton setTitleColor:[UIColor colorWithWhite:1.0f alpha:0.4f]
							forState:UIControlStateHighlighted];
	self.deleteButton.titleLabel.font = [UIFont systemFontOfSize:17];
	self.deleteButton.titleLabel.shadowOffset = CGSizeMake(0, -1);
	[self.deleteButton setTitleShadowColor:[UIColor colorWithWhite:0.0f alpha:0.55f]
								  forState:UIControlStateNormal];
	self.deleteButton.hidden = YES;
	[self.deleteButton addTarget:self action:@selector(deletePressed)
				forControlEvents:UIControlEventTouchUpInside];
	[self.view addSubview:self.deleteButton];

	[self refreshDots];
}

- (void)buildField {
	self.field = [[UITextField alloc] initWithFrame:CGRectZero];
	self.field.borderStyle = UITextBorderStyleRoundedRect;
	self.field.secureTextEntry = YES;
	self.field.returnKeyType = UIReturnKeyDone;
	self.field.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.field.autocorrectionType = UITextAutocorrectionTypeNo;
	self.field.font = [UIFont systemFontOfSize:17];
	self.field.delegate = self;
	self.field.placeholder = TGStr_PrivacySettings_Passcode();
	[self.view addSubview:self.field];
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation {
	if ([TGDevice isPadIdiom])
		return YES;
	return UIInterfaceOrientationIsPortrait(orientation);
}

- (BOOL)shouldAutorotate {
	return [TGDevice isPadIdiom];
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	return [TGDevice isPadIdiom] ? UIInterfaceOrientationMaskAll
								 : UIInterfaceOrientationMaskPortrait;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self.view setNeedsLayout];
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	[self updateLockoutDisplay];
	if (self.field && ![self isLockedOut])
		[self.field becomeFirstResponder];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGRect bounds = self.view.bounds;
	CGFloat top = 34.0f;

	if (self.field) {
		CGFloat width = MIN(bounds.size.width - 40.0f, 360.0f);
		self.titleLabel.frame = CGRectMake(0, top, bounds.size.width, 22.0f);
		self.field.frame = CGRectMake(floor((bounds.size.width - width) / 2.0f),
			top + 40.0f, width, 31.0f);
		return;
	}

	CGFloat column = MIN(bounds.size.width, 420.0f);
	CGFloat side = floor(MIN(84.0f, (column - 48.0f) / 3.0f - 14.0f));
	CGFloat gapX = floor((column - side * 3.0f) / 4.0f);
	CGFloat gapY = floor(MIN(gapX, 14.0f));
	CGFloat gridWidth = side * 3.0f + gapX * 2.0f;
	CGFloat gridHeight = side * 4.0f + gapY * 3.0f;
	CGFloat left = floor((bounds.size.width - gridWidth) / 2.0f);

	CGFloat headHeight = 22.0f + 18.0f + 14.0f;
	CGFloat gridTop = floor((bounds.size.height - gridHeight + headHeight) / 2.0f);
	gridTop = MAX(gridTop, top + headHeight + 8.0f);
	if (gridTop + gridHeight > bounds.size.height - 10.0f)
		gridTop = bounds.size.height - 10.0f - gridHeight;

	CGFloat headTop = MAX(top, gridTop - headHeight - 8.0f);
	self.titleLabel.frame = CGRectMake(0, headTop, bounds.size.width, 22.0f);

	CGFloat dotSide = 14.0f;
	CGFloat dotGap = 22.0f;
	CGFloat dotsWidth = dotSide * kPasscodeSimpleLength + dotGap * (kPasscodeSimpleLength - 1);
	self.dotsView.frame = CGRectMake(floor((bounds.size.width - dotsWidth) / 2.0f),
		headTop + 32.0f, dotsWidth, dotSide);
	for (NSInteger i = 0; i < self.dots.count; i++)
		[self.dots[i] setFrame:CGRectMake(i * (dotSide + dotGap), 0, dotSide, dotSide)];

	for (NSInteger i = 0; i < self.keys.count; i++) {
		NSInteger row = i < 9 ? i / 3 : 3;
		NSInteger col = i < 9 ? i % 3 : 1;
		[self.keys[i] setFrame:CGRectMake(left + col * (side + gapX),
								   gridTop + row * (side + gapY), side, side)];
	}
	self.deleteButton.frame = CGRectMake(left + 2 * (side + gapX),
		gridTop + 3 * (side + gapY), side, side);
}

- (void)refreshDots {
	UIImage *empty = TGPasscodeDotArt(14.0f, NO);
	UIImage *filled = TGPasscodeDotArt(14.0f, YES);
	for (NSInteger i = 0; i < self.dots.count; i++)
		[self.dots[i] setImage:i < self.entry.length ? filled : empty];
	self.deleteButton.hidden = self.entry.length == 0;
}

- (void)keyPressed:(TGPasscodeKeyButton *)sender {
	if ([self isLockedOut])
		return;
	if (self.entry.length >= kPasscodeSimpleLength)
		return;
	[self.entry appendString:sender.digit];
	[self refreshDots];
	if (self.entry.length < kPasscodeSimpleLength)
		return;
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(submit) object:nil];
	[self performSelector:@selector(submit) withObject:nil afterDelay:kPasscodeSubmitDelay];
}

- (void)deletePressed {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(submit) object:nil];
	if (!self.entry.length)
		return;
	[self.entry deleteCharactersInRange:NSMakeRange(self.entry.length - 1, 1)];
	[self refreshDots];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	if ([self isLockedOut])
		return NO;
	[self.entry setString:textField.text ?: @""];
	[self submit];
	return NO;
}

- (void)submit {
	if ([self isLockedOut]) {
		[self refuse];
		return;
	}
	NSString *typed = [self.entry copy];
	if (self.verify && self.verify(typed)) {
		[self stopLockoutTimer];
		if (self.onUnlock)
			self.onUnlock();
		return;
	}
	[self refuse];
	[self updateLockoutDisplay];
}

- (void)refuse {
	[self.entry setString:@""];
	self.field.text = @"";
	[self refreshDots];
	[self shakeView:self.field ?: self.dotsView];
}

- (void)reset {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(submit) object:nil];
	[self.entry setString:@""];
	self.field.text = @"";
	[self refreshDots];
	[self updateLockoutDisplay];
	if (self.field && self.isViewLoaded && self.view.window && ![self isLockedOut])
		[self.field becomeFirstResponder];
}

- (BOOL)isLockedOut {
	return self.lockoutRemaining && self.lockoutRemaining() > 0;
}

- (void)updateLockoutDisplay {
	NSTimeInterval remaining = self.lockoutRemaining ? self.lockoutRemaining() : 0;
	BOOL lockedOut = remaining > 0;

	CGFloat alpha = lockedOut ? 0.35f : 1.0f;
	for (TGPasscodeKeyButton *key in self.keys) {
		key.enabled = !lockedOut;
		key.alpha = alpha;
	}
	self.deleteButton.enabled = !lockedOut;
	self.dotsView.alpha = alpha;
	self.field.enabled = !lockedOut;
	self.field.alpha = alpha;

	if (lockedOut) {
		self.titleLabel.text = TGStr_EnterPasscode_TryAgainInSecondsFormat((int)ceil(remaining));
		if (self.field && self.view.window)
			[self.field resignFirstResponder];
		if (!self.lockoutTimer)
			self.lockoutTimer = [NSTimer scheduledTimerWithTimeInterval:kPasscodeLockoutTickInterval target:self
				selector:@selector(lockoutTick) userInfo:nil repeats:YES];
		return;
	}

	[self stopLockoutTimer];
	self.titleLabel.text = TGStr_EnterPasscode_EnterPasscode();
}

- (void)lockoutTick {
	[self updateLockoutDisplay];
}

- (void)stopLockoutTimer {
	[self.lockoutTimer invalidate];
	self.lockoutTimer = nil;
}

- (void)shakeView:(UIView *)view {
	if (!view)
		return;
	CGRect original = view.frame;
	CGRect right = original;
	right.origin.x = original.origin.x + kPasscodeShakeOffset;
	CGRect left = original;
	left.origin.x = original.origin.x - kPasscodeShakeOffset;

	[UIView animateWithDuration:kPasscodeShakeHalfDuration delay:0.0
		options:UIViewAnimationOptionAutoreverse
		animations:^{
			view.frame = right;
		} completion:^(BOOL finished) {
			if (!finished) {
				view.frame = original;
				return;
			}
			[UIView animateWithDuration:kPasscodeShakeHalfDuration delay:0.0
				options:(UIViewAnimationOptionRepeat | UIViewAnimationOptionAutoreverse)
				animations:^{
					[UIView setAnimationRepeatCount:kPasscodeShakeRepeatCount];
					view.frame = left;
				} completion:^(__unused BOOL innerFinished) {
					view.frame = original;
				}];
		}];
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	[self.lockoutTimer invalidate];
}

@end

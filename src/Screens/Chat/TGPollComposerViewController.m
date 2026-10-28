#import "TGPollComposerViewController.h"
#import "TDError.h"
#import "TDOptionValue.h"
#import "TGFlattenNetwork.h"
#import "TGPollComposerScreen.h"

#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Network.h"
#import "TGTableRow.h"

static const NSUInteger kTGPollOptionLengthMax = 100;
static const NSInteger kTGPollOptionCountMin = 2;

@interface TGPollComposerViewController () <TGPollComposerScreenSource>
@property (nonatomic, copy) NSString *questionText;
@property (nonatomic, copy) NSString *explanationText;
@property (nonatomic, strong) NSMutableArray *optionTexts;
@property (nonatomic, assign) NSInteger optionLimit;
@property (nonatomic, assign) NSInteger correctOption;
@property (nonatomic, assign) BOOL anonymous;
@property (nonatomic, assign) BOOL multipleAnswers;
@property (nonatomic, assign) BOOL quizMode;
@property (nonatomic, assign) BOOL sending;
@end

@implementation TGPollComposerViewController

- (instancetype)init {
	__block __weak TGPollComposerViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPollComposerScreenBuild(source); } style:TGPollComposerScreenStyle()];
	if (self) {
		source = self;
		_questionText = @"";
		_explanationText = @"";
		_optionTexts = [NSMutableArray arrayWithObjects:@"", @"", nil];
		_correctOption = -1;
		_anonymous = YES;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadOptionCountLimit];
}

- (void)loadOptionCountLimit {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] optionNamed:@"poll_answer_count_max" completion:^(TDOptionValue *value, TDError *error) {
		TGPollComposerViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		NSNumber *number = TGNetworkOptionNumber(value);
		if (!number)
			return;
		NSInteger limit = [number integerValue];
		if (limit < kTGPollOptionCountMin)
			return;
		strongSelf.optionLimit = limit;
		[strongSelf appendEmptyOptionIfNeeded];
		[strongSelf refreshScreen];
	}];
}

- (NSString *)trimmed:(NSString *)text {
	return [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)appendEmptyOptionIfNeeded {
	if (self.optionLimit == 0 || (NSInteger)self.optionTexts.count >= self.optionLimit)
		return;
	if (![self.optionTexts.lastObject length])
		return;
	[self.optionTexts addObject:@""];
}

- (void)setOptionText:(NSString *)text atIndex:(NSInteger)index {
	if (index >= (NSInteger)self.optionTexts.count)
		return;
	self.optionTexts[(NSUInteger)index] = text;
	[self appendEmptyOptionIfNeeded];
	[self refreshScreen];
}

- (void)removeOptionAtIndex:(NSInteger)index {
	if (index >= (NSInteger)self.optionTexts.count)
		return;
	[self.optionTexts removeObjectAtIndex:(NSUInteger)index];
	if (self.correctOption == index)
		self.correctOption = -1;
	else if (self.correctOption > index)
		self.correctOption -= 1;
	while ((NSInteger)self.optionTexts.count < kTGPollOptionCountMin)
		[self.optionTexts addObject:@""];
	[self appendEmptyOptionIfNeeded];
	[self refreshScreen];
}

- (void)toggleCorrectOption:(NSInteger)index {
	self.correctOption = self.correctOption == index ? -1 : index;
	[self refreshScreen];
}

- (NSString *)optionPlaceholderAtIndex:(NSInteger)index {
	BOOL trailingBlank = index + 1 == (NSInteger)self.optionTexts.count
		&& (NSInteger)self.optionTexts.count > kTGPollOptionCountMin
		&& ![self.optionTexts[(NSUInteger)index] length];
	if (trailingBlank)
		return TGStr_CreatePoll_AddOption();
	return [NSString stringWithFormat:@"%@ %ld", TGStr_CreatePoll_OptionPlaceholder(), (long)(index + 1)];
}

- (NSArray *)optionRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.optionTexts.count; index++) {
		NSString *text = self.optionTexts[(NSUInteger)index];
		TGTableRow *row = [TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"option_%ld", (long)index]
													  title:nil
													   text:text
												placeholder:[self optionPlaceholderAtIndex:index]
													numeric:NO
													 secure:NO
													changed:^(NSString *value) { [weakSelf setOptionText:value atIndex:index]; }];
		row = [[row limitedToLength:kTGPollOptionLengthMax] returningToNext];
		row = [row fillingRow];
		if (text.length) {
			row.removeTitle = TGStr_Common_Delete();
			row.removeAction = ^{ [weakSelf removeOptionAtIndex:index]; };
		}
		if (self.quizMode)
			row = [row markedWhen:index == self.correctOption tappedWith:^{ [weakSelf toggleCorrectOption:index]; }];
		[rows addObject:row];
	}
	return rows;
}

- (NSString *)optionsFooter {
	if (self.quizMode)
		return TGStr_CreatePoll_QuizTip();
	if (self.optionLimit == 0)
		return nil;
	if ((NSInteger)self.optionTexts.count >= self.optionLimit)
		return TGStr_CreatePoll_AllOptionsAdded();
	return TGStr_CreatePoll_AddMoreOptions(self.optionLimit - (NSInteger)self.optionTexts.count);
}

- (NSString *)settingsFooter {
	return self.quizMode ? TGStr_CreatePoll_QuizInfo() : TGStr_CreatePoll_AnonymousFooter();
}

- (BOOL)allowsMultiple {
	return !self.quizMode;
}

- (void)setQuestionText:(NSString *)questionText {
	_questionText = [questionText copy];
	[self refreshScreen];
}

- (void)setExplanationText:(NSString *)explanationText {
	_explanationText = [explanationText copy];
	[self refreshScreen];
}

- (void)setQuizMode:(BOOL)quizMode {
	[self.view endEditing:YES];
	_quizMode = quizMode;
	if (quizMode)
		self.multipleAnswers = NO;
	else
		self.correctOption = -1;
	[self refreshScreen];
}

- (BOOL)isPollValid {
	if (![self trimmed:self.questionText].length)
		return NO;
	NSInteger filled = 0;
	BOOL correctIsFilled = NO;
	for (NSInteger index = 0; index < (NSInteger)self.optionTexts.count; index++) {
		if (![self trimmed:self.optionTexts[(NSUInteger)index]].length)
			continue;
		filled++;
		if (self.correctOption == index)
			correctIsFilled = YES;
	}
	if (filled < kTGPollOptionCountMin)
		return NO;
	if (self.optionLimit == 0 || filled > self.optionLimit)
		return NO;
	if (self.quizMode && !correctIsFilled)
		return NO;
	return YES;
}

- (BOOL)canSend {
	return !self.sending && [self isPollValid];
}

- (void)sendPressed {
	if (!self.canSend)
		return;
	[self.view endEditing:YES];

	NSString *question = [self trimmed:self.questionText];
	NSMutableArray *options = [NSMutableArray array];
	NSInteger correct = -1;
	for (NSInteger index = 0; index < (NSInteger)self.optionTexts.count; index++) {
		NSString *text = [self trimmed:self.optionTexts[(NSUInteger)index]];
		if (!text.length)
			continue;
		if (self.quizMode && self.correctOption == index)
			correct = (NSInteger)options.count;
		[options addObject:text];
	}
	if (!question.length || options.count < kTGPollOptionCountMin)
		return;
	if (self.quizMode && correct < 0)
		return;

	NSString *explanation = self.quizMode ? [self trimmed:self.explanationText] : @"";
	self.sending = YES;
	[self refreshScreen];

	void (^finish)(NSString *, NSArray *, BOOL, BOOL, NSInteger, NSString *, void (^)(BOOL)) = self.onSend;
	if (!finish) {
		[self closeSelf];
		return;
	}

	__weak typeof(self) weakSelf = self;
	finish(question, options, self.anonymous,
		self.quizMode ? NO : self.multipleAnswers, correct, explanation, ^(BOOL success) {
			TGPollComposerViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (success) {
				[strongSelf closeSelf];
				return;
			}
			strongSelf.sending = NO;
			[strongSelf refreshScreen];
		});
}

- (void)cancelPressed {
	[self closeSelf];
}

- (void)closeSelf {
	[self.view endEditing:YES];
	if (self.navigationController.viewControllers.count > 1) {
		[self.navigationController popViewControllerAnimated:YES];
		return;
	}
	UIViewController *presenting = self.presentingViewController;
	if (!presenting)
		presenting = self.navigationController.presentingViewController;
	if (presenting)
		[presenting dismissViewControllerAnimated:YES completion:nil];
	else
		[self dismissViewControllerAnimated:YES completion:nil];
}

@end

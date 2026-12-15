#import "TGInlineQueryResultsViewController.h"
#import "TGInlineQueryResultsListBridge.h"
#import "TGInlineQueryResultsModels.h"
#import "TGInlineResultItem.h"
#import "TGInlineResultImageSource.h"
#import "TGTableScreen.h"

static const NSUInteger kInlineQueryMaxVisibleRows = 4;

@interface TGInlineQueryResultsViewController ()

@property (nonatomic, strong) TGInlineQueryResultsListBridge *list;

@end

@implementation TGInlineQueryResultsViewController {
	NSArray *_results;
	NSString *_buttonText;
}

- (instancetype)init {
	TGInlineQueryResultsListBridge *list = [[TGInlineQueryResultsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_results = @[];
	return self;
}

- (CGFloat)heightForResultCount:(NSUInteger)count {
	CGFloat rowHeight = self.screen.fidelity.rowHeight;
	if (rowHeight == TGTableFidelityUIKit)
		rowHeight = self.tableView.rowHeight;
	NSInteger visible = MIN((NSInteger)count, (NSInteger)kInlineQueryMaxVisibleRows);
	if (visible == 0)
		visible = 1;
	return visible * rowHeight;
}

- (void)setButtonText:(NSString *)buttonText {
	_buttonText = buttonText.length ? [buttonText copy] : nil;
}

- (void)showResults:(NSArray *)results {
	_results = [results isKindOfClass:NSArray.class] ? results : @[];
	self.list.models = _results;
	[self refreshScreen];
	self.tableView.contentOffset = CGPointZero;
	[self setVisible:(_results.count > 0 || _buttonText.length > 0)];
}

- (void)appendResults:(NSArray *)results {
	NSArray *addition = [results isKindOfClass:NSArray.class] ? results : @[];
	if (!addition.count)
		return;
	_results = [_results arrayByAddingObjectsFromArray:addition];
	self.list.models = _results;
	[self refreshScreen];
}

- (void)clear {
	if (self.view.hidden && _results.count == 0 && !_buttonText.length)
		return;
	_results = @[];
	_buttonText = nil;
	self.list.models = _results;
	[TGInlineResultImageSource clearThumbnails];
	[self refreshScreen];
	[self setVisible:NO];
}

- (void)setVisible:(BOOL)visible {
	if (self.view.hidden == !visible)
		return;
	self.view.hidden = !visible;
	if (self.onVisibilityChanged)
		self.onVisibilityChanged(visible);
}

#pragma mark - bridge

- (NSString *)screenTitle {
	return @"";
}

- (NSString *)buttonTitle {
	return _buttonText ?: @"";
}

- (BOOL)hasButton {
	return _buttonText.length > 0;
}

- (BOOL)hasMore {
	return _results.count > 0;
}

- (void)loadModelsWithCompletion:(void (^)(TGInlineQueryResultsModels *container, NSError *error))completion {
	TGInlineQueryResultsModels *container = [[TGInlineQueryResultsModels alloc] init];
	container.models = _results;
	completion(container, nil);
}

- (void)selectModel:(TGInlineResultItem *)model {
	TGInlineResultItem *result = model;
	[self clear];
	if (self.onResultPicked)
		self.onResultPicked(result);
}

- (void)buttonPressed {
	void (^onButtonPicked)(void) = self.onButtonPicked;
	[self clear];
	if (onButtonPicked)
		onButtonPicked();
}

- (void)loadMoreResults {
	if (self.onNeedsMoreResults)
		self.onNeedsMoreResults();
}

@end

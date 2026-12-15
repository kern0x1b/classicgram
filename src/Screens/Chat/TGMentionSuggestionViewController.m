#import "TGMentionSuggestionViewController.h"
#import "TGMentionSuggestionFields.h"
#import "TGMentionSuggestionListBridge.h"
#import "TGMentionSuggestionModels.h"
#import "TGTableScreen.h"

static const NSUInteger kMentionSuggestionMaxVisibleRows = 4;

@interface TGMentionSuggestionViewController ()

@property (nonatomic, strong) TGMentionSuggestionListBridge *list;

@end

@implementation TGMentionSuggestionViewController {
	NSArray *_rows;
}

- (instancetype)init {
	TGMentionSuggestionListBridge *list = [[TGMentionSuggestionListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_rows = @[];
	return self;
}

- (CGFloat)heightForCandidateCount:(NSUInteger)count {
	CGFloat rowHeight = self.screen.fidelity.rowHeight;
	if (rowHeight == TGTableFidelityUIKit)
		rowHeight = self.tableView.rowHeight;
	NSInteger visible = MIN((NSInteger)count, (NSInteger)kMentionSuggestionMaxVisibleRows);
	if (visible == 0)
		visible = 1;
	return visible * rowHeight;
}

- (void)showCandidates:(NSArray *)candidates {
	NSArray *safe = [candidates isKindOfClass:NSArray.class] ? candidates : @[];
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:safe.count];
	for (id candidate in safe) {
		TGMentionSuggestionRow *row = [[TGMentionSuggestionRow alloc] init];
		row.candidate = candidate;
		[rows addObject:row];
	}
	_rows = rows;
	self.list.models = rows;
	[self refreshScreen];
	self.tableView.contentOffset = CGPointZero;
	[self setVisible:(rows.count > 0)];
}

- (void)clear {
	if (self.view.hidden && _rows.count == 0)
		return;
	_rows = @[];
	self.list.models = _rows;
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

- (void)loadModelsWithCompletion:(void (^)(TGMentionSuggestionModels *container, NSError *error))completion {
	TGMentionSuggestionModels *container = [[TGMentionSuggestionModels alloc] init];
	container.models = _rows;
	completion(container, nil);
}

- (void)selectModel:(TGMentionSuggestionRow *)model {
	id candidate = model.candidate;
	[self clear];
	if (self.onCandidatePicked)
		self.onCandidatePicked(candidate);
}

@end

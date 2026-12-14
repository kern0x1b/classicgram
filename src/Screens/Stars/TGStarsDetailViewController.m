#import "TGStarsDetailViewController.h"
#import "TGStarsDetailListBridge.h"
#import "TGStarsDetailModels.h"
#import "TGStarsDetailRowModel.h"

@interface TGStarsDetailViewController () <TGStarsDetailListHandler>
@property (nonatomic, strong) TGStarsDetailListBridge *list;
@end

@implementation TGStarsDetailViewController

- (id)initWithTitle:(NSString *)title
			  pairs:(NSArray *)pairs
			comment:(NSString *)comment {
	TGStarsDetailListBridge *list = [[TGStarsDetailListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.title = title;
		_pairs = pairs;
		_comment = comment;
	}
	return self;
}

- (void)setPairs:(NSArray *)pairs {
	_pairs = pairs;
	[self refreshModels];
}

- (void)setComment:(NSString *)comment {
	_comment = comment;
	[self refreshModels];
}

- (void)setActions:(NSArray *)actions {
	_actions = actions;
	[self refreshModels];
}

- (void)setActionsComment:(NSString *)actionsComment {
	_actionsComment = actionsComment;
	[self refreshModels];
}

- (void)setBusy:(BOOL)busy {
	_busy = busy;
	[self refreshModels];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if (self.busy)
		self.busy = NO;
}

- (NSString *)screenTitle {
	return self.title;
}

- (NSString *)commentText {
	return self.comment;
}

- (NSString *)actionsCommentText {
	return self.actionsComment;
}

- (BOOL)hasActions {
	return self.actions.count > 0;
}

- (BOOL)actionsEnabled {
	return !self.busy;
}

- (NSArray *)builtDetailModels {
	NSMutableArray *models = [NSMutableArray array];
	NSInteger index = 0;
	for (NSArray *pair in self.pairs) {
		[models addObject:[TGStarsDetailRowModel modelWithIdentifier:[NSString stringWithFormat:@"pair_%ld", (long)index]
			title:pair[0]
			detail:pair[1]
			muted:NO
			destructive:NO
			accent:NO
			index:index]];
		index++;
	}
	return models;
}

- (NSArray *)builtActionModels {
	NSMutableArray *models = [NSMutableArray array];
	NSInteger index = 0;
	for (NSDictionary *action in self.actions) {
		BOOL destructive = !self.busy && [action[@"destructive"] boolValue];
		[models addObject:[TGStarsDetailRowModel modelWithIdentifier:[NSString stringWithFormat:@"action_%ld", (long)index]
			title:action[@"title"]
			detail:action[@"value"]
			muted:self.busy
			destructive:destructive
			accent:(!self.busy && !destructive)
			index:index]];
		index++;
	}
	return models;
}

- (void)refreshModels {
	self.list.detailsModels = [self builtDetailModels];
	self.list.actionsModels = [self builtActionModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGStarsDetailModels *container, NSError *error))completion {
	TGStarsDetailModels *container = [[TGStarsDetailModels alloc] init];
	container.details = [self builtDetailModels];
	container.actions = [self builtActionModels];
	completion(container, nil);
}

- (void)selectDetailsModel:(TGStarsDetailRowModel *)model {
	(void)model;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	self.tappedRowRect = [tableView rectForRowAtIndexPath:indexPath];
	[super tableView:tableView didSelectRowAtIndexPath:indexPath];
}

- (void)selectActionsModel:(TGStarsDetailRowModel *)model {
	if (model.index < 0 || model.index >= (NSInteger)self.actions.count)
		return;
	void (^block)(void) = self.actions[(NSUInteger)model.index][@"block"];
	if (block)
		block();
}

@end

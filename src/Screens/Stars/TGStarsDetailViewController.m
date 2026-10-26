#import "TGStarsDetailViewController.h"
#import "TGStarsDetailScreen.h"
#import "TGTableRow.h"

@interface TGStarsDetailViewController () <TGStarsDetailScreenSource>
@end

@implementation TGStarsDetailViewController

- (id)initWithTitle:(NSString *)title
			  pairs:(NSArray *)pairs
			comment:(NSString *)comment {
	__block __weak TGStarsDetailViewController *source = nil;
	self = [super initWithBuilder:^{ return TGStarsDetailScreenBuild(source); } style:TGStarsDetailScreenStyle()];
	if (self) {
		source = self;
		self.title = title;
		_pairs = pairs;
		_comment = comment;
	}
	return self;
}

- (void)setPairs:(NSArray *)pairs {
	_pairs = pairs;
	[self refreshScreen];
}

- (void)setComment:(NSString *)comment {
	_comment = comment;
	[self refreshScreen];
}

- (void)setActions:(NSArray *)actions {
	_actions = actions;
	[self refreshScreen];
}

- (void)setActionsComment:(NSString *)actionsComment {
	_actionsComment = actionsComment;
	[self refreshScreen];
}

- (void)setBusy:(BOOL)busy {
	_busy = busy;
	[self refreshScreen];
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

- (NSArray *)pairRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (NSArray *pair in self.pairs) {
		NSString *identifier = [NSString stringWithFormat:@"pair_%ld", (long)index];
		[rows addObject:[TGTableRow valueRowWithIdentifier:identifier title:pair[0] detail:pair[1] copyable:NO]];
		index++;
	}
	return rows;
}

- (NSArray *)actionRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (NSDictionary *action in self.actions) {
		TGTableRowTone tone = TGTableRowToneAccent;
		if (self.busy)
			tone = TGTableRowToneMuted;
		else if ([action[@"destructive"] boolValue])
			tone = TGTableRowToneDestructive;
		void (^block)(void) = action[@"block"];
		NSString *identifier = [NSString stringWithFormat:@"action_%ld", (long)index];
		TGTableRow *row = [TGTableRow linkRowWithIdentifier:identifier title:action[@"title"] tone:tone action:block];
		row.detail = action[@"value"];
		row.enabled = !self.busy;
		[rows addObject:row];
		index++;
	}
	return rows;
}

@end

#import "UGTableReloadCoalescer.h"

@interface UGTableReloadCoalescer ()
@property (nonatomic, weak) UITableView *tableView;
@property (nonatomic, assign) BOOL reloadPending;
@end

@implementation UGTableReloadCoalescer

- (instancetype)initWithTableView:(UITableView *)tableView {
	self = [super init];
	if (self)
		_tableView = tableView;
	return self;
}

- (void)setNeedsReload {
	if (self.reloadPending || !self.tableView)
		return;
	self.reloadPending = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		UGTableReloadCoalescer *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.reloadPending = NO;
		[strongSelf.tableView reloadData];
	});
}

@end

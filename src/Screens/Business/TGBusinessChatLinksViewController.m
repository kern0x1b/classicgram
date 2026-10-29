#import "TGBusinessChatLinksViewController.h"
#import "TGChatLinksDataSource.h"
#import "TGChatLinksScreen.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGBusinessChatLinkEditViewController.h"
#import "TGTheme.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TDLib.h"

static const NSInteger kBusinessChatLinkDefaultLimit = 5;

@interface TGBusinessChatLinksViewController ()
@property (nonatomic, strong) TGChatLinksDataSource *source;
@end

@implementation TGBusinessChatLinksViewController

- (instancetype)init {
	TGChatLinksDataSource *source = [[TGChatLinksDataSource alloc] init];
	source.links = @[];
	source.linkLimit = kBusinessChatLinkDefaultLimit;
	self = [super initWithBuilder:^{ return TGChatLinksScreenBuild(source); } style:TGChatLinksScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onCreate = ^{
			[weakSelf pushEditorForLink:nil];
		};
		source.onLimitReached = ^{
			[weakSelf showAlert:TGStr_Business_Links_ErrorTooManyLinks()];
		};
		source.onLinkTapped = ^(NSInteger index) {
			[weakSelf showActionsForLinkAtIndex:index];
		};
		source.onDelete = ^(TDBusinessChatLink *link) {
			[weakSelf deleteLink:link.link];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];

	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessChatLinkCountMaxWithCompletion:^(NSInteger maxCount, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf && error == nil && maxCount > 0)
			strongSelf.source.linkLimit = maxCount;
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessChatLinksWithCompletion:^(NSArray<TDBusinessChatLink *> *links, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.source.loaded = YES;
		strongSelf.source.loadFailed = error != nil;
		strongSelf.source.links = links ? links : @[];
		[strongSelf refreshScreen];
	}];
}

- (void)showActionsForLinkAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.source.links.count)
		return;
	TDBusinessChatLink *link = self.source.links[(NSUInteger)index];
	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_PeerInfo_Gifts_Context_CopyLink() action:@"copy"]];
	[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Edit() action:@"edit"]];
	TGActionSheetAction *remove = [TGActionSheetAction alloc];
	remove = [remove initWithTitle:TGStr_Common_Delete()
							action:@"delete"
							  type:TGActionSheetActionTypeDestructive];
	[actions addObject:remove];
	TGActionSheetAction *cancel = [TGActionSheetAction alloc];
	cancel = [cancel initWithTitle:TGStr_Common_Cancel()
							action:@"cancel"
							  type:TGActionSheetActionTypeCancel];
	[actions addObject:cancel];
	NSString *sheetTitle = link.title.length ? link.title : link.link;
	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:sheetTitle
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 __strong typeof(weakSelf) strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 if ([action isEqualToString:@"copy"]) {
							 [UIPasteboard generalPasteboard].string = link.link;
							 [TGSnackbar showInView:strongSelf.view text:TGStr_Story_ToastLinkCopied() seconds:2 onCommit:nil];
						 } else if ([action isEqualToString:@"edit"]) {
							 [strongSelf pushEditorForLink:link];
						 } else if ([action isEqualToString:@"delete"]) {
							 [strongSelf deleteLink:link.link];
						 }
					 }
						  target:self];
	NSIndexPath *rowIndexPath = [NSIndexPath indexPathForRow:index inSection:0];
	UITableViewCell *rowCell = [self.tableView cellForRowAtIndexPath:rowIndexPath];
	CGRect anchorRect = rowCell ? rowCell.frame
		: CGRectMake(CGRectGetMidX(self.tableView.bounds), CGRectGetMidY(self.tableView.bounds), 1, 1);
	[sheet tg_showFromRect:anchorRect inView:self.tableView];
}

- (void)pushEditorForLink:(TDBusinessChatLink *)link {
	TGBusinessChatLinkEditViewController *editor = [[TGBusinessChatLinkEditViewController alloc] initWithLink:link];
	__weak typeof(self) weakSelf = self;
	editor.onSaved = ^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf reload];
	};
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)deleteLink:(NSString *)link {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService deleteBusinessChatLink:link completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil)
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Toast_CouldNotDeleteChatLink()
						   seconds:2
						  onCommit:nil];
		[strongSelf reload];
	}];
}

- (void)showAlert:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

@end

#import "TGBusinessChatLinksViewController.h"
#import "TGChatLinksContent.h"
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

@interface TGBusinessChatLinkRow : NSObject <TGChatLinksItem>

@property (nonatomic, copy) NSString *linkId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;

@end

@implementation TGBusinessChatLinkRow

@end

@interface TGBusinessChatLinksViewController () <TGChatLinksBridge>

@property (nonatomic, strong) NSArray<TDBusinessChatLink *> *links;
@property (nonatomic, assign) BOOL linksLoaded;
@property (nonatomic, assign) BOOL linksLoadFailed;
@property (nonatomic, assign) NSInteger linkLimit;

@end

@implementation TGBusinessChatLinksViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	self.bridge = self;
	self.links = @[];
	self.linkLimit = kBusinessChatLinkDefaultLimit;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessChatLinkCountMaxWithCompletion:^(NSInteger maxCount, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf && error == nil && maxCount > 0)
			strongSelf.linkLimit = maxCount;
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessChatLinksWithCompletion:^(NSArray<TDBusinessChatLink *> *links, TDError *error) {
		TGBusinessChatLinksViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.linksLoaded = YES;
		strongSelf.linksLoadFailed = error != nil;
		strongSelf.links = links ? links : @[];
		completion(error != nil ? [NSError errorWithDomain:@"TGBusinessChatLinksViewController" code:0 userInfo:nil] : nil);
	}];
}

- (TGChatLinksContent *)content {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDBusinessChatLink *link in self.links)
		[rows addObject:[self rowForLink:link]];
	TGChatLinksContent *content = [[TGChatLinksContent alloc] init];
	content.isLoading = !self.linksLoaded;
	content.loadFailed = self.linksLoadFailed;
	content.linkRows = rows;
	return content;
}

- (TGBusinessChatLinkRow *)rowForLink:(TDBusinessChatLink *)link {
	NSString *address = link.link;
	NSString *title = link.title;
	NSString *text = link.text.text;
	NSInteger views = link.viewCount;
	NSString *clicksText = views == 0
		? TGStr_Business_Links_ItemNoClicks()
		: TGStr_Business_Links_ItemClickCount(views);
	TGBusinessChatLinkRow *row = [[TGBusinessChatLinkRow alloc] init];
	row.linkId = address;
	row.title = title.length ? title : address;
	row.subtitle = [NSString stringWithFormat:@"%@ · %@", text.length ? text : address, clicksText];
	return row;
}

- (void)createLink {
	if (self.links.count >= (NSUInteger)self.linkLimit) {
		[self showAlert:TGStr_Business_Links_ErrorTooManyLinks()];
		return;
	}
	[self pushEditorForLink:nil];
}

- (void)selectItem:(id<TGChatLinksItem>)item {
	NSUInteger index = [self.links indexOfObjectPassingTest:^BOOL(TDBusinessChatLink *link, NSUInteger idx, BOOL *stop) {
		return [link.link isEqualToString:item.linkId];
	}];
	if (index == NSNotFound)
		return;
	[self showActionsForLinkAtIndex:(NSInteger)index];
}

- (void)deleteLinkAt:(NSInteger)value {
	if (value < 0 || (NSUInteger)value >= self.links.count)
		return;
	NSMutableArray *remaining = [self.links mutableCopy];
	TDBusinessChatLink *link = remaining[(NSUInteger)value];
	[remaining removeObjectAtIndex:(NSUInteger)value];
	self.links = remaining;
	[self deleteLink:link.link];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
	}];
}

- (void)showActionsForLinkAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.links.count)
		return;
	TDBusinessChatLink *link = self.links[(NSUInteger)index];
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

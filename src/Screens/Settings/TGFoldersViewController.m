#import "TGListBackground.h"
#import "TGFoldersViewController.h"
#import "TGFoldersInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+ChatList.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"

@implementation TGFoldersViewController

- (id)init {
	return [self initWithStyle:UITableViewStyleGrouped];
}

- (id)initWithStyle:(UITableViewStyle)style {
	self = [super initWithStyle:style];
	if (self) {
		_folderId = 0;
		_activeLinkIndex = -1;
	}
	return self;
}

#pragma mark - lifecycle

- (void)viewDidLoad {
	[super viewDidLoad];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	self.inviteLinks = [NSMutableArray array];
	self.avatarImages = [NSMutableDictionary dictionary];
	self.avatarsRequested = [NSMutableSet set];

	[self applyTheme];
	[self buildStatusLabel];
	TGApplyRTLTableMirroring(self.tableView);

	self.title = self.folderId ? TGStr_ChatListFolder_TitleEdit() : TGStr_ChatListFolder_TitleCreate();
	[self buildEditorButtons];
	[self loadDraft];
	[self loadChosenChatLimit];
	if (self.folderId)
		[self loadInviteLinks];
	else
		[self loadFolderLimit];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self.tableView reloadData];
}

- (void)viewWillLayoutSubviews {
	[super viewWillLayoutSubviews];
	[self layoutStatusLabel];
}

- (void)applyTheme {
	self.tableView.backgroundColor = TGGroupedListBackground();
	self.tableView.separatorColor = [[TGTheme shared] groupedSeparatorColour];
	if (self.navigationController.navigationBar)
		[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

#pragma mark - chrome

- (void)buildEditorButtons {
	UIButton *done = [TGIcons headerButtonWithTitle:TGStr_Common_Done() bold:YES
											 target:self
											 action:@selector(saveDraft)];
	self.navigationItem.rightBarButtonItem =
		[[UIBarButtonItem alloc] initWithCustomView:done];
}

#pragma mark - status label

- (void)buildStatusLabel {
	self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.statusLabel.backgroundColor = [UIColor clearColor];
	self.statusLabel.textAlignment = NSTextAlignmentCenter;
	self.statusLabel.font = [UIFont systemFontOfSize:15];
	self.statusLabel.numberOfLines = 3;
	self.statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.statusLabel.userInteractionEnabled = NO;
	self.statusLabel.hidden = YES;
	[self.tableView addSubview:self.statusLabel];
}

- (void)layoutStatusLabel {
	if (!self.statusLabel || self.statusLabel.hidden)
		return;
	CGRect bounds = self.tableView.bounds;
	self.statusLabel.frame = CGRectMake(kCaptionInset,
		floor((bounds.size.height - 60) / 2), bounds.size.width - kCaptionInset * 2, 60);
	[self.tableView bringSubviewToFront:self.statusLabel];
}

- (void)showStatus:(NSString *)text {
	if (!text.length) {
		self.statusLabel.hidden = YES;
		return;
	}
	self.statusLabel.text = text;
	self.statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.statusLabel.hidden = NO;
	[self layoutStatusLabel];
}

@end

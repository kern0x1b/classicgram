#import "TGGroupMembersViewController.h"
#import "TGSearchDebounce.h"
#import "TGGroupMembersListBridge.h"
#import "TGGroupMemberFields.h"
#import "TGGroupMemberRow.h"
#import "TGGroupMembersViewControllerInternal.h"
#import "TGMembersStatusText.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGAlertView.h"
#import "TGPopupMenu.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationCatalog.h"
#import "TGTableRow.h"
#import "TGClient+ChatState.h"
#import "TGClient+Groups.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Privacy.h"
#import "TGContactsService.h"
#import "TDLib.h"
#import "TDError.h"
#import "TGOwnershipTransferWaitText.h"
#import "TGTheme.h"
#import "TGProfileViewController.h"
#import "TGMemberRightsViewController.h"
#import "TGGroupAddMembersViewController.h"
#import "TGGroupPublicLinkViewController.h"
#import "TGPrivacyViewController.h"
#import "TGGroupMembersViewControllerCategories.h"

const NSInteger kMemberPageSize = 50;
const NSInteger kMemberDurationDay = 86400;
const NSInteger kMemberDurationWeek = 604800;
const NSInteger kMemberDurationMonth = 2592000;

NSString *TGMembersDurationText(NSInteger untilDate) {
	if (untilDate <= 0)
		return TGStr_MessageTimer_Forever();
	return [TGDateUtils stringForDateAndTime:(int)untilDate];
}


@implementation TGGroupMembersViewController

- (instancetype)init {
	TGGroupMembersListBridge *list = [[TGGroupMembersListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_members = [NSArray array];
	}
	return self;
}

- (void)viewDidLoad {
	self.mode = (self.initialMode >= 0 && self.initialMode < (NSInteger)[self modeTitles].count) ? self.initialMode : 0;
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[super viewDidLoad];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[TGPopupMenu dismiss];
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	[TGPopupMenu dismiss];
	if (_chatMemberObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_chatMemberObserverToken];
	if (_userStatusObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userStatusObserverToken];
}


@end

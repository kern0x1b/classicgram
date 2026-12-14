#import "TDUser.h"
#import "TDError.h"
#import "TGNewGroupMembersViewController.h"
#import "TGNewGroupMembersListBridge.h"
#import "TGNewGroupMembersModels.h"
#import "TGNewGroupMemberFields.h"
#import "TGContactName.h"
#import "TGChatViewController.h"
#import "TDLib.h"
#import "TGGroupService.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGGroupInviteLinkOffer.h"

@interface TGNewGroupMembersViewController () <TGNewGroupMembersListHandler, UIAlertViewDelegate>
@property (nonatomic, strong) TGNewGroupMembersListBridge *list;
@end

@interface TGNewGroupMembersViewController ()
@property (nonatomic, strong) UILabel *nextLabel;
@property (nonatomic, assign) BOOL creatingGroup;
@end

@implementation TGNewGroupMembersViewController

- (instancetype)init {
	TGNewGroupMembersListBridge *list = [[TGNewGroupMembersListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_selected = [NSMutableArray array];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.nextButton = [UIButton buttonWithType:UIButtonTypeCustom];
	[TGIcons styleHeaderButton:self.nextButton];
	[self.nextButton addTarget:self action:@selector(nextTapped)
			  forControlEvents:UIControlEventTouchUpInside];
	self.nextLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.nextLabel.textColor = [UIColor whiteColor];
	self.nextLabel.textAlignment = NSTextAlignmentCenter;
	self.nextLabel.backgroundColor = [UIColor clearColor];
	self.nextLabel.font = [UIFont boldSystemFontOfSize:12];
	self.nextLabel.userInteractionEnabled = NO;
	[self.nextButton addSubview:self.nextLabel];
	self.navigationItem.rightBarButtonItem =
		[[UIBarButtonItem alloc] initWithCustomView:self.nextButton];
	[self updateNextButton];
}

- (void)updateNextButton {
	NSString *title = self.selected.count
		? TGStr_NewGroupMembers_NextWithCount((int)self.selected.count)
		: TGStr_Common_Next();
	self.nextLabel.text = title;
	CGSize size = [title sizeWithFont:self.nextLabel.font];
	self.nextButton.frame = CGRectMake(0, 0, size.width + 16, 30);
	self.nextLabel.frame = self.nextButton.bounds;
	self.nextButton.enabled = self.selected.count > 0;
	self.nextButton.alpha = self.selected.count ? 1.0f : 0.5f;
}

- (void)loadModelsWithCompletion:(void (^)(TGNewGroupMembersModels *container, NSError *error))completion {
	TGNewGroupMembersModels *container = [[TGNewGroupMembersModels alloc] init];
	container.models = self.contacts;
	completion(container, nil);
}

- (BOOL)isSelectedModel:(TDUser *)model {
	return TGNewGroupMemberChosen(model, self.selected);
}

- (void)selectModel:(TDUser *)model {
	NSNumber *userId = @(model.identifier);
	if ([self.selected containsObject:userId])
		[self.selected removeObject:userId];
	else
		[self.selected addObject:userId];
	[self updateNextButton];
	[self refreshScreen];
}

- (void)nextTapped {
	if (!self.selected.count || self.creatingGroup)
		return;
	UIAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_Compose_NewGroup()
						 message:TGStr_GroupInfo_GroupNamePlaceholder()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_Create(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)index {
	if (index == alertView.cancelButtonIndex)
		return;
	if (self.creatingGroup)
		return;
	NSString *title = [[alertView textFieldAtIndex:0].text
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!title.length)
		return;
	self.creatingGroup = YES;
	self.nextButton.enabled = NO;
	__weak typeof(self) weakSelf = self;
	[TGGroupService createBasicGroupWithUserIds:[self.selected copy]
										  title:title
									 completion:^(TDCreatedBasicGroupChat *created, TDError *error) {
							   TGNewGroupMembersViewController *strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   strongSelf.creatingGroup = NO;
							   strongSelf.nextButton.enabled = strongSelf.selected.count > 0;
							   if (error) {
								   [[[TGAlertView alloc] initWithTitle:nil
																	message:TGStr_NewGroupMembers_CouldNotCreateGroup()
																   delegate:nil
														  cancelButtonTitle:TGStr_Common_OK()
														  otherButtonTitles:nil] show];
								   return;
							   }
							   TGChatViewController *vc = [[TGChatViewController alloc] init];
							   vc.chatId = created.chatId;
							   vc.chatTitle = title;
							   NSMutableArray *stack = [strongSelf.navigationController.viewControllers mutableCopy];
							   [stack removeObject:strongSelf];
							   [stack addObject:vc];
							   [strongSelf.navigationController setViewControllers:stack animated:YES];

							   NSMutableArray *failed = [NSMutableArray array];
							   for (TDFailedToAddMember *entry in created.failedToAddMembers.failedToAddMembers)
								   [failed addObject:@(entry.userId)];
							   if (failed.count == 0)
								   return;
							   NSMutableDictionary *names = [NSMutableDictionary dictionaryWithCapacity:failed.count];
							   for (TDUser *user in strongSelf.contacts) {
								   NSNumber *userId = @(user.identifier);
								   if (userId)
									   [names setObject:TGContactName(user) forKey:userId];
							   }
							   TGOfferInviteLinkToRestrictedUsers(vc, created.chatId, failed, names, nil);
						   }];
}

@end

#import "TDError.h"
#import "TGNewGroupMembersViewController.h"
#import "TGNewGroupMembersScreen.h"
#import "TGNewGroupMemberData.h"
#import "TGContactName.h"
#import "TGChatViewController.h"
#import "TGClient+Groups.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGTableRow.h"
#import "TGGroupInviteLinkOffer.h"

@interface TGNewGroupMembersViewController () <TGNewGroupMembersScreenSource, UIAlertViewDelegate>
@end

@implementation TGNewGroupMembersViewController

- (instancetype)init {
	__block __weak TGNewGroupMembersViewController *source = nil;
	self = [super initWithBuilder:^{ return TGNewGroupMembersScreenBuild(source); } style:TGNewGroupMembersScreenStyle()];
	if (self) {
		source = self;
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

- (NSArray *)contactRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.contacts.count];
	__weak typeof(self) weakSelf = self;
	NSInteger index = 0;
	for (NSDictionary *user in self.contacts) {
		NSNumber *userId = [user[@"id"] isKindOfClass:NSNumber.class] ? user[@"id"] : nil;
		NSString *identifier = [NSString stringWithFormat:@"contact_%ld", (long)index];
		index++;
		BOOL selected = userId && [self.selected containsObject:userId];
		TGNewGroupMemberData *data = [TGNewGroupMemberData dataWithTitle:TGContactName(user) selected:selected];
		TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier height:(NSInteger)kContactRowHeight data:data];
		if (userId)
			row = [row tappedWith:^{
				[weakSelf toggleUserId:userId];
			}];
		[rows addObject:row];
	}
	return rows;
}

- (void)toggleUserId:(NSNumber *)userId {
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
	TGClient *client = [TGClient shared];
	[client createBasicGroupWithTitle:title
							  userIds:[self.selected copy]
						   completion:^(int64_t chatId, NSArray *failedUserIds, TDError *error) {
							   TGNewGroupMembersViewController *strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   strongSelf.creatingGroup = NO;
							   strongSelf.nextButton.enabled = strongSelf.selected.count > 0;
							   if (error) {
								   [[[UIAlertView alloc] initWithTitle:nil
																	message:TGStr_NewGroupMembers_CouldNotCreateGroup()
																   delegate:nil
														  cancelButtonTitle:TGStr_Common_OK()
														  otherButtonTitles:nil] show];
								   return;
							   }
							   TGChatViewController *vc = [[TGChatViewController alloc] init];
							   vc.chatId = chatId;
							   vc.chatTitle = title;
							   NSMutableArray *stack = [strongSelf.navigationController.viewControllers mutableCopy];
							   [stack removeObject:strongSelf];
							   [stack addObject:vc];
							   [strongSelf.navigationController setViewControllers:stack animated:YES];

							   NSArray *failed = [failedUserIds isKindOfClass:NSArray.class]
								   ? failedUserIds
								   : [NSArray array];
							   if (failed.count == 0)
								   return;
							   NSMutableDictionary *names = [NSMutableDictionary dictionaryWithCapacity:failed.count];
							   for (NSDictionary *user in strongSelf.contacts) {
								   NSNumber *userId = [user[@"id"] isKindOfClass:NSNumber.class] ? user[@"id"] : nil;
								   if (userId)
									   [names setObject:TGContactName(user) forKey:userId];
							   }
							   TGOfferInviteLinkToRestrictedUsers(vc, chatId, failed, names, nil);
						   }];
}

@end

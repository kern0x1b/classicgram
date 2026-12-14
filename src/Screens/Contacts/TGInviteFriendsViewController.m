#ifdef TG_DEMO
#import "TGDemoSupport.h"
#endif
#import "TGInviteFriendsViewController.h"
#import "TGInviteFriendsListBridge.h"
#import "TGInviteFriendFields.h"
#import "TGStrings.h"
#import <MessageUI/MessageUI.h>

@interface TGInviteFriendsViewController () <TGInviteFriendsListHandler, MFMessageComposeViewControllerDelegate> {
	NSMutableSet *_selected;
}
@property (nonatomic, strong) TGInviteFriendsListBridge *list;
@end

@implementation TGInviteFriendsViewController

- (instancetype)init {
	TGInviteFriendsListBridge *list = [[TGInviteFriendsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self == nil)
		return nil;
	_list = list;
	list.handler = self;
	_selected = [NSMutableSet set];
	return self;
}

- (NSString *)inviteButtonTitle {
	return _selected.count
		? TGStr_Contacts_InviteFriendsButtonWithCount((int)_selected.count)
		: TGStr_Contacts_InviteFriendsButton();
}

- (BOOL)canInvite {
	return _selected.count > 0;
}

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	completion(self.entries, nil);
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	NSString *phone = TGInviteFriendPhone(model);
	return phone.length && [_selected containsObject:phone];
}

- (void)selectModel:(NSDictionary *)model {
	NSString *phone = TGInviteFriendPhone(model);
	if (!phone.length)
		return;
	[self toggleEntry:phone];
}

- (void)toggleEntry:(NSString *)phone {
	if ([_selected containsObject:phone])
		[_selected removeObject:phone];
	else
		[_selected addObject:phone];
	[self refreshScreen];
}

- (void)shareFallback {
	NSString *text = self.inviteText.length ? self.inviteText : nil;
	if (!text.length)
		return;
#ifdef TG_DEMO
	TGDemoRefuseOutwardAction();
#else
	UIActivityViewController *sheet = [[UIActivityViewController alloc]
		initWithActivityItems:@[ text ]
		applicationActivities:nil];
	[self presentViewController:sheet animated:YES completion:nil];
#endif
}

- (void)invite {
	if (!_selected.count)
		return;
	NSMutableArray *recipients = [NSMutableArray array];
	for (NSDictionary *entry in (self.entries)) {
		NSString *phone = TGInviteFriendPhone(entry);
		if (phone.length && [_selected containsObject:phone])
			[recipients addObject:[NSString stringWithFormat:@"+%@", phone]];
	}
	if (!recipients.count)
		return;

#ifdef TG_DEMO
	TGDemoRefuseOutwardAction();
#else
	if (![MFMessageComposeViewController canSendText]) {
		[self shareFallback];
		return;
	}
	MFMessageComposeViewController *composer = [[MFMessageComposeViewController alloc] init];
	composer.recipients = recipients;
	if (self.inviteText.length)
		composer.body = self.inviteText;
	composer.messageComposeDelegate = self;
	[self presentViewController:composer animated:YES completion:nil];
#endif
}

- (void)messageComposeViewController:(MFMessageComposeViewController *)controller didFinishWithResult:(MessageComposeResult)result {
	[self dismissViewControllerAnimated:YES completion:nil];
	if (result == MessageComposeResultSent)
		[self.navigationController popViewControllerAnimated:YES];
}

@end

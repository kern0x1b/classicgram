#ifdef TG_DEMO
#import "TGDemoSupport.h"
#endif
#import "TGInviteFriendsViewController.h"
#import "TGInviteFriendsListBridge.h"
#import "TGInviteFriendsModels.h"
#import "TGInviteFriendFields.h"
#import "TGStrings.h"
#import <dlfcn.h>

@interface TGMessageComposerShim : UIViewController
+ (BOOL)canSendText;
- (void)setRecipients:(NSArray *)recipients;
- (void)setBody:(NSString *)body;
- (void)setMessageComposeDelegate:(id)delegate;
@end

#ifndef TG_DEMO
static Class TGMessageComposerClass(void) {
	Class cls = NSClassFromString(@"MFMessageComposeViewController");
	if (cls)
		return cls;
	dlopen("/System/Library/Frameworks/MessageUI.framework/MessageUI", RTLD_LAZY);
	return NSClassFromString(@"MFMessageComposeViewController");
}

static BOOL TGCanSendSMS(void) {
	Class cls = TGMessageComposerClass();
	if (!cls || ![cls respondsToSelector:@selector(canSendText)])
		return NO;
	NSMethodSignature *signature = [cls methodSignatureForSelector:@selector(canSendText)];
	if (!signature)
		return NO;
	NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
	invocation.selector = @selector(canSendText);
	invocation.target = cls;
	[invocation invoke];
	BOOL result = NO;
	[invocation getReturnValue:&result];
	return result;
}
#endif

@interface TGInviteFriendsViewController () <TGInviteFriendsListHandler> {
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

- (void)loadModelsWithCompletion:(void (^)(TGInviteFriendsModels *container, NSError *error))completion {
	TGInviteFriendsModels *container = [[TGInviteFriendsModels alloc] init];
	container.models = self.entries;
	completion(container, nil);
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
	Class composerClass = TGCanSendSMS() ? TGMessageComposerClass() : nil;
	if (!composerClass) {
		[self shareFallback];
		return;
	}
	TGMessageComposerShim *composer = [[composerClass alloc] init];
	if (!composer) {
		[self shareFallback];
		return;
	}
	if ([composer respondsToSelector:@selector(setRecipients:)])
		[composer setRecipients:recipients];
	if (self.inviteText.length && [composer respondsToSelector:@selector(setBody:)])
		[composer setBody:self.inviteText];
	if ([composer respondsToSelector:@selector(setMessageComposeDelegate:)])
		[composer setMessageComposeDelegate:self];
	[self presentModalViewController:composer animated:YES];
#endif
}

- (void)messageComposeViewController:(id)controller didFinishWithResult:(int)result {
	[self dismissModalViewControllerAnimated:YES];
	[self.navigationController popViewControllerAnimated:YES];
}

@end

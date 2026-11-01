#ifdef TG_DEMO
#import "TGDemoSupport.h"
#endif
#import "TGInviteFriendsViewController.h"
#import "TGInviteFriendsScreen.h"
#import "TGTableRow.h"
#import "TGContactsViewControllerInternal.h"
#import "TGLocalization.h"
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

@interface TGInviteFriendsViewController () <TGInviteFriendsScreenSource> {
	NSMutableSet *_selected;
}

@end

@implementation TGInviteFriendsViewController

- (instancetype)init {
	self = [super init];
	if (self == nil)
		return nil;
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

- (NSString *)nameForEntry:(NSDictionary *)entry {
	NSString *first = TGContactString(entry, @"first_name");
	NSString *last = TGContactString(entry, @"last_name");
	NSString *name = [[NSString stringWithFormat:@"%@ %@", first, last]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	return name.length ? name : [NSString stringWithFormat:@"+%@", TGContactString(entry, @"phone")];
}

- (NSArray *)entryRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[(self.entries ?: @[]) enumerateObjectsUsingBlock:^(NSDictionary *entry, NSUInteger index, BOOL *stop) {
		NSString *phone = TGContactString(entry, @"phone");
		NSString *detail = phone.length ? [NSString stringWithFormat:@"+%@", phone] : @"";
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"entry.%lu", (unsigned long)index]
														  title:[self nameForEntry:entry]
													   subtitle:detail
														 action:nil];
		if (phone.length)
			row = [[row tappedWith:^{ [weakSelf toggleEntry:phone]; }] checkedWhen:[_selected containsObject:phone]];
		[rows addObject:row];
	}];
	return rows;
}

- (void)toggleEntry:(NSString *)phone {
	if ([_selected containsObject:phone])
		[_selected removeObject:phone];
	else
		[_selected addObject:phone];
	[self refreshScreen];
}

- (void)shareFallback {
	NSString *text = self.inviteText.length ? self.inviteText : @"";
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
	for (NSDictionary *entry in (self.entries ?: @[])) {
		NSString *phone = TGContactString(entry, @"phone");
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

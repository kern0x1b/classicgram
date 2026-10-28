#import "TGClient+ChatManagement.h"
#import "TGSettingValueText.h"
#import "TGSecretChatViewController.h"
#import "TGSecretChatScreen.h"
#import "TGChatViewController.h"
#import "TGClient.h"
#import "TGClient+SecretChats.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGHexColour.h"
#import "TGTableRow.h"
#import "TGTableFingerprintData.h"

static const NSInteger kSecretChatFingerprintRowHeight = 210;

static UIImage *TGSecretKeyImage(NSArray *cells) {
	if (![cells isKindOfClass:NSArray.class] || cells.count < 144)
		return nil;
	static const int palette[4] = {0xffffff, 0xd5e6f3, 0x2d5775, 0x2f99c9};
	CGFloat side = 8.0f;
	UIGraphicsBeginImageContextWithOptions(CGSizeMake(side * 12, side * 12), YES, 0.0f);
	CGContextRef context = UIGraphicsGetCurrentContext();
	for (NSInteger i = 0; i < 144; i++) {
		id value = cells[(NSUInteger)i];
		NSInteger index = [value isKindOfClass:NSNumber.class] ? ([value intValue] & 3) : 0;
		CGContextSetFillColorWithColor(context, TGColourFromHex(palette[index]).CGColor);
		CGContextFillRect(context, CGRectMake((i % 12) * side, (i / 12) * side, side, side));
	}
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

@interface TGSecretChatViewController () <TGSecretChatScreenSource>
@property (nonatomic, strong) id secretChatStateChangedObserverToken;
@property (nonatomic, strong) id autoDeleteTimeChangedObserverToken;
@property (nonatomic, strong) TGTableFingerprintData *fingerprintData;
@end

@implementation TGSecretChatViewController

- (id)init {
	__block __weak TGSecretChatViewController *source = nil;
	self = [super initWithBuilder:^{ return TGSecretChatScreenBuild(source); } style:TGSecretChatScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.stateText = TGStr_Channel_NotificationLoading();
	self.sendText = @"";
	self.ladder = [TGClient autoDeleteLadder];
	__weak typeof(self) weakSelf = self;
	self.secretChatStateChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGSecretChatStateDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf secretChatStateChanged:note];
				}];
	self.autoDeleteTimeChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGChatMessageAutoDeleteTimeDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf autoDeleteTimeChanged:note];
				}];
	[self reloadState];
	[self reloadTimers];
	[self reloadKey];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.secretChatStateChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.secretChatStateChangedObserverToken];
	if (self.autoDeleteTimeChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.autoDeleteTimeChangedObserverToken];
}

- (void)secretChatStateChanged:(NSNotification *)note {
	if (self.secretChatId == 0 ||
		![note.object respondsToSelector:@selector(intValue)] ||
		[(NSNumber *)note.object intValue] != self.secretChatId)
		return;
	[self reloadState];
	[self reloadKey];
}

- (void)autoDeleteTimeChanged:(NSNotification *)note {
	if (self.chatId == 0 ||
		![note.object respondsToSelector:@selector(longLongValue)] ||
		[(NSNumber *)note.object longLongValue] != self.chatId)
		return;
	[self reloadTimers];
}

- (NSString *)wordingForState:(NSString *)state {
	if ([state isEqualToString:@"ready"])
		return TGStr_SecretChat_StateReady();
	if ([state isEqualToString:@"pending"])
		return TGStr_SecretChat_StateWaiting();
	if ([state isEqualToString:@"closed"])
		return TGStr_SecretChat_StateCancelled();
	return state.length ? state : TGStr_SecretChat_StateUnknown();
}

- (void)reloadState {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] secretChatInfoForChat:self.chatId completion:^(NSDictionary *info, TDError *error) {
		TGSecretChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.stateText = TGStr_SecretChat_Unavailable();
			[strongSelf refreshScreen];
			return;
		}
		NSNumber *secretId = [info[@"secretChatId"] isKindOfClass:NSNumber.class]
			? info[@"secretChatId"]
			: nil;
		strongSelf.secretChatId = secretId ? secretId.intValue : 0;
		NSString *state = [info[@"state"] isKindOfClass:NSString.class] ? info[@"state"] : @"";
		strongSelf.rawState = state;
		strongSelf.stateText = [strongSelf wordingForState:state];
		if (!strongSelf.peerName.length) {
			NSString *name = [info[@"name"] isKindOfClass:NSString.class] ? info[@"name"] : nil;
			if (name.length)
				strongSelf.peerName = name;
		}
		[strongSelf refreshScreen];
	}];
	[[TGClient shared] canSendInSecretChat:self.chatId
								completion:^(BOOL canSend, NSString *state, TDError *error) {
									TGSecretChatViewController *strongSelf = weakSelf;
									if (!strongSelf)
										return;
									strongSelf.sendText = error != nil ? TGStr_SecretChat_Unavailable() : (canSend ? @"" : TGStr_SecretChat_CannotSendYet());
									[strongSelf refreshScreen];
								}];
}

- (void)reloadTimers {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] autoDeleteTimeForChat:self.chatId completion:^(NSInteger seconds, TDError *error) {
		TGSecretChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error == nil) {
			strongSelf.ttl = seconds;
		strongSelf.ttlKnown = YES;
		}
		[strongSelf refreshScreen];
	}];
	[[TGClient shared] defaultAutoDeleteTimeWithCompletion:^(NSInteger seconds, TDError *error) {
		BOOL failed = error != nil;
		TGSecretChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.defaultTtl = failed ? strongSelf.defaultTtl : seconds;
		strongSelf.defaultTtlKnown = !failed;
		strongSelf.defaultTtlFailed = failed;
		[strongSelf refreshScreen];
	}];
}

- (void)reloadKey {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] encryptionKeyGridForChat:self.chatId completion:^(NSArray *cells, TDError *error) {
		if (error != nil)
			return;
		TGSecretChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		UIImage *image = TGSecretKeyImage(cells);
		if (!image)
			return;
		[[TGClient shared] encryptionKeyHashForChat:strongSelf.chatId completion:^(NSString *base64, TDError *error) {
			if (error != nil)
				return;
			TGSecretChatViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			[innerSelf showKeyImage:image hash:base64];
		}];
	}];
}

- (void)showKeyImage:(UIImage *)image hash:(NSString *)base64 {
	NSString *peerName = self.peerName.length ? self.peerName : TGStr_SecretChat_Title();
	self.fingerprintData = [TGTableFingerprintData dataWithImage:image
														 caption:TGStr_EncryptionKey_Description(peerName, peerName)
													 fingerprint:[base64 isKindOfClass:NSString.class] ? base64 : @""];
	[self refreshScreen];
}

- (NSString *)screenTitle {
	return self.peerName.length ? self.peerName : TGStr_SecretChat_Title();
}

- (NSString *)stateHeader {
	return TGStr_SecretChat_Title();
}

- (NSString *)stateFooter {
	return self.sendText.length ? self.sendText : nil;
}

- (NSString *)autodeleteHeader {
	return TGStr_GlobalAutodeleteSettings_SetConfirmTitle();
}

- (NSString *)autodeleteFooter {
	return TGStr_AutoremoveSetup_TimerInfoChat();
}

- (NSArray *)stateRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *status = [TGTableRow valueRowWithIdentifier:@"status"
													  title:TGStr_SecretChat_Status()
													 detail:self.stateText ?: @""
												   copyable:NO];
	TGTableRow *open = [TGTableRow disclosureRowWithIdentifier:@"open"
														 title:TGStr_SavedMessages_OpenChat()
														detail:@""
														action:^{ [weakSelf openChat]; }];
	return @[ status, open ];
}

- (NSArray *)autodeleteRows {
	__weak typeof(self) weakSelf = self;
	NSString *ttlDetail = self.ttlKnown ? [TGClient autoDeleteTitleForSeconds:self.ttl] : @"…";
	TGTableRow *ttl = [TGTableRow disclosureRowWithIdentifier:@"ttl"
														title:TGStr_AutoremoveSetup_Title()
													   detail:ttlDetail
													   action:^{ [weakSelf chooseTTL]; }];
	NSString *defaultDetail = TGSettingValueText(self.defaultTtlKnown, self.defaultTtlFailed,
		[TGClient autoDeleteTitleForSeconds:self.defaultTtl]);
	TGTableRow *defaults = [TGTableRow disclosureRowWithIdentifier:@"default"
															 title:TGStr_SecretChat_DefaultForNewChats()
															detail:defaultDetail
															action:^{ [weakSelf chooseDefaultTTL]; }];
	return @[ ttl, defaults ];
}

- (NSArray *)terminateRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow destructiveRowWithIdentifier:@"terminate"
												title:TGStr_SecretChat_Terminate()
											  enabled:YES
											   action:^{ [weakSelf confirmTerminate]; }] ];
}

- (NSArray *)keyRows {
	if (!self.fingerprintData)
		return @[];
	return @[ [TGTableRow componentRowWithIdentifier:@"fingerprint"
											  height:kSecretChatFingerprintRowHeight
												data:self.fingerprintData] ];
}

- (void)chooseTTL {
	if (![self.rawState isEqualToString:@"ready"]) {
		[[[UIAlertView alloc] initWithTitle:nil
									message:TGStr_SecretChat_CannotChangeTimerNow()
								   delegate:nil
						  cancelButtonTitle:TGStr_Common_OK()
						  otherButtonTitles:nil] show];
		return;
	}
	[self showLadderWithTag:1 title:TGStr_GlobalAutodeleteSettings_SetConfirmTitle()];
}

- (void)chooseDefaultTTL {
	[self showLadderWithTag:2 title:TGStr_SecretChat_DefaultForNewChats()];
}

- (void)confirmTerminate {
	UIActionSheet *sheet = [[UIActionSheet alloc]
				 initWithTitle:TGStr_ChatList_DeleteSecretChatConfirmation(self.peerName.length ? self.peerName : TGStr_SecretChat_Title())
					  delegate:self
			 cancelButtonTitle:nil
		destructiveButtonTitle:TGStr_AuthSessions_Terminate()
			 otherButtonTitles:TGStr_SecretChat_TerminateAndDeleteHistory(), nil];
	sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.tag = 3;
	NSIndexPath *terminatePath = [NSIndexPath indexPathForRow:0 inSection:2];
	[sheet tg_showFromRect:[self.tableView rectForRowAtIndexPath:terminatePath] inView:self.tableView];
}

- (void)showLadderWithTag:(NSInteger)tag title:(NSString *)title {
	UIActionSheet *sheet = [UIActionSheet alloc];
	sheet = [sheet initWithTitle:title
						delegate:self
			   cancelButtonTitle:nil
		  destructiveButtonTitle:nil
			   otherButtonTitles:nil];
	for (NSDictionary *entry in self.ladder) {
		NSString *entryTitle = [entry isKindOfClass:NSDictionary.class] ? entry[@"title"] : nil;
		if ([entryTitle isKindOfClass:NSString.class])
			[sheet addButtonWithTitle:entryTitle];
	}
	sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.tag = tag;
	UIView *view = self.navigationController.view;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds), 1, 1) inView:view];
}

- (void)openChat {
	if (self.chatId != 0) {
		TGChatViewController *vc = [[TGChatViewController alloc] init];
		vc.chatId = self.chatId;
		vc.chatTitle = self.peerName.length ? self.peerName : TGStr_SecretChat_Title();
		[self.navigationController pushViewController:vc animated:YES];
		return;
	}
	if (self.secretChatId == 0) {
		[[[UIAlertView alloc] initWithTitle:nil
									message:TGStr_Contacts_ThisSecretChatIsNotAvailable()
								   delegate:nil
						  cancelButtonTitle:TGStr_Common_OK()
						  otherButtonTitles:nil] show];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] openSecretChatId:self.secretChatId completion:^(int64_t chatId, TDError *error) {
		TGSecretChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[[[UIAlertView alloc] initWithTitle:nil
										message:TGStr_Contacts_CouldNotOpenThisSecretChat()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		strongSelf.chatId = chatId;
		[strongSelf openChat];
	}];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;
	if (sheet.tag == 3) {
		BOOL deleteHistory = (index != sheet.destructiveButtonIndex);
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] closeSecretChatForChat:self.chatId
									deleteHistory:deleteHistory
									   completion:^(TDError *error) {
			TGSecretChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error != nil) {
				[TGSnackbar showInView:strongSelf.navigationController.view
								  text:TGStr_Toast_CouldNotTerminateSecretChat()
							   seconds:2
							  onCommit:nil];
				return;
			}
			[strongSelf.navigationController popViewControllerAnimated:YES];
		}];
		return;
	}
	if (index < 0 || index >= (NSInteger)self.ladder.count)
		return;
	NSDictionary *entry = self.ladder[(NSUInteger)index];
	if (![entry isKindOfClass:NSDictionary.class])
		return;
	NSInteger seconds = [entry[@"seconds"] integerValue];
	if (sheet.tag == 1) {
		if (![self.rawState isEqualToString:@"ready"]) {
			[self reloadState];
			return;
		}
		NSInteger previous = self.ttl;
		self.ttl = seconds;
		self.ttlKnown = YES;
		[self refreshScreen];

		__weak typeof(self) weakSelf = self;
		[[TGClient shared] setChat:self.chatId autoDeleteSeconds:seconds completion:^(TDError *error) {
			TGSecretChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				strongSelf.ttl = previous;
				[strongSelf refreshScreen];
				[[[UIAlertView alloc] initWithTitle:nil
											message:TGStr_SecretChat_TimerCouldNotBeChanged()
										   delegate:nil
								  cancelButtonTitle:TGStr_Common_OK()
								  otherButtonTitles:nil] show];
				return;
			}
			[strongSelf reloadTimers];
		}];
		return;
	}
	NSInteger previousDefault = self.defaultTtl;
	self.defaultTtl = seconds;
	self.defaultTtlKnown = YES;
	self.defaultTtlFailed = NO;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setDefaultAutoDeleteTime:seconds
									 completion:^(TDError *error) {
		TGSecretChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.defaultTtl = previousDefault;
			[strongSelf refreshScreen];
			[[[UIAlertView alloc] initWithTitle:nil
										message:TGStr_SecretChat_TimerCouldNotBeChanged()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		[strongSelf reloadTimers];
	}];
}

@end

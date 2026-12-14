#import "TGStoryPostOptions.h"
#import "TGStoryPostOptionsContent.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGLocalization.h"
#import "TGStoryAudience.h"
#import "TGStoryContactPicker.h"
#import "TGStoryPeriod.h"
#import "TGStrings.h"

static NSString *TGStoryPeriodTitle(NSInteger seconds) {
	NSInteger hours = 24;
	if (seconds == TGStoryPeriodSixHours)
		hours = 6;
	else if (seconds == TGStoryPeriodTwelveHours)
		hours = 12;
	else if (seconds == TGStoryPeriodTwoDays)
		hours = 48;
	return TGStr_MessageTimer_Hours(hours);
}

static NSString *TGStoryPrivacyTitle(NSString *privacy) {
	if ([privacy isEqualToString:@"contacts"])
		return TGStr_PrivacySettings_LastSeenContacts();
	if ([privacy isEqualToString:@"closeFriends"])
		return TGStr_Story_Privacy_CategoryCloseFriends();
	if ([privacy isEqualToString:@"selected"])
		return TGStr_Story_Privacy_CategorySelectedContacts();
	return TGStr_Story_Privacy_CategoryEveryone();
}

@interface TGStoryPostOptions () <TGStoryPostOptionsBridge>
@end

@implementation TGStoryPostOptions {
	UIView *_overlay;
	UILabel *_overlayLabel;
	UIProgressView *_overlayProgress;
}

- (instancetype)init {
	self = [super init];
	if (self)
		self.bridge = self;
	return self;
}

#pragma mark - the screen's content

- (TGStoryPostOptionsContent *)content {
	TGStoryPostOptionsContent *content = [[TGStoryPostOptionsContent alloc] init];
	content.previewImage = self.preview;
	content.caption = self.caption;
	content.showsChat = self.chatTitle.length > 0;
	content.chatTitle = self.chatTitle;
	content.showsPrivacy = self.showsPrivacy;
	content.privacyDetail = [self privacyDetail];
	content.showsPrivacyExceptions = TGStoryAudienceAllowsExceptions(self.privacy);
	content.privacyExceptDetail = [self privacyExceptDetail];
	content.periodDetail = [self periodDetail];
	content.periodFooter = self.premium ? nil : TGStr_Story_DurationsOtherThan24HoursNeedPremium();
	content.areasDetail = [self areasDetail];
	content.areasFooter = TGStr_Story_Areas_Footer();
	content.pageFooter = TGStr_Story_KeepsOnPageAfterExpires();
	content.toProfile = self.toProfile;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (completion)
		completion(nil);
}

- (NSString *)privacyDetail {
	return [self.privacy isEqualToString:@"selected"]
		? TGStr_Story_ContextPrivacy_LabelOnlySelected((NSInteger)self.userIds.count)
		: TGStoryPrivacyTitle(self.privacy);
}

- (NSString *)privacyExceptDetail {
	return self.userIds.count
		? TGStr_Story_ContextPrivacy_LabelOnlySelected((NSInteger)self.userIds.count)
		: TGStr_GroupInfo_SharedMediaNone();
}

- (NSString *)periodDetail {
	return TGStoryPeriodTitle(self.period);
}

- (NSString *)areasDetail {
	return self.areas.count
		? TGStr_Story_Areas_LuAdded((unsigned long)self.areas.count)
		: TGStr_GroupInfo_SharedMediaNone();
}

#pragma mark - the busy overlay

- (void)buildOverlay {
	_overlay = [[UIView alloc] initWithFrame:self.view.bounds];
	_overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	_overlay.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.4f];

	CGFloat plateWidth = MIN(240.0f, self.view.bounds.size.width - 60.0f);
	CGRect plateFrame = CGRectMake(floor((self.view.bounds.size.width - plateWidth) / 2.0f),
		floor((self.view.bounds.size.height - 96.0f) / 2.0f),
		plateWidth, 96.0f);
	UIView *plate = [[UIView alloc] initWithFrame:plateFrame];
	plate.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
		UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin |
		UIViewAutoresizingFlexibleBottomMargin;
	plate.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.75f];
	plate.layer.cornerRadius = 10.0f;
	[_overlay addSubview:plate];

	_overlayLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 18, plateWidth - 24, 20)];
	_overlayLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	_overlayLabel.backgroundColor = [UIColor clearColor];
	_overlayLabel.textColor = [UIColor whiteColor];
	_overlayLabel.textAlignment = NSTextAlignmentCenter;
	_overlayLabel.font = [UIFont boldSystemFontOfSize:14];
	_overlayLabel.text = TGStr_Stories_Uploading0();
	[plate addSubview:_overlayLabel];

	_overlayProgress = [[UIProgressView alloc] initWithProgressViewStyle:
			UIProgressViewStyleDefault];
	_overlayProgress.frame = CGRectMake(16, 48, plateWidth - 32, 9);
	_overlayProgress.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	_overlayProgress.progress = 0.0f;
	[plate addSubview:_overlayProgress];

	UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc]
		initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
	spinner.center = CGPointMake(plateWidth / 2.0f, 74.0f);
	spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
		UIViewAutoresizingFlexibleRightMargin;
	[spinner startAnimating];
	[plate addSubview:spinner];

	[self.view addSubview:_overlay];
}

- (void)setBusy:(BOOL)busy {
	[self.view endEditing:YES];
	self.navigationItem.leftBarButtonItem.enabled = !busy;
	self.navigationItem.rightBarButtonItem.enabled = !busy;
	self.tableView.userInteractionEnabled = !busy;

	if (!busy) {
		_overlay.hidden = YES;
		return;
	}
	if (_overlay == nil)
		[self buildOverlay];
	[self.view bringSubviewToFront:_overlay];
	_overlay.hidden = NO;
	[self setProgress:0.0f];
}

- (void)setProgress:(float)fraction {
	if (_overlay == nil || _overlay.hidden)
		return;
	if (fraction < 0.0f)
		fraction = 0.0f;
	if (fraction > 1.0f)
		fraction = 1.0f;
	_overlayProgress.progress = fraction;
	_overlayLabel.text = fraction >= 1.0f
		? TGStr_Stories_Posting()
		: TGStr_Share_UploadProgress((int)(fraction * 100.0f));
}

#pragma mark - actions

- (void)cancelPressed {
	[self.view endEditing:YES];
	void (^cancel)(void) = self.onCancel;
	self.onCancel = nil;
	if (cancel != nil)
		cancel();
}

- (void)postPressed {
	[self.view endEditing:YES];
	if (self.onPost != nil)
		self.onPost();
}

- (void)changeCaption:(NSString *)value {
	self.caption = value;
}

- (void)changeToProfile:(BOOL)value {
	self.toProfile = value;
}

- (void)changeChat {
	if (self.onChangeChat != nil)
		self.onChangeChat();
}

- (void)changePrivacy {
	NSArray *titles = [NSArray arrayWithObjects:
			TGStr_Story_Privacy_CategoryEveryone(),
			TGStr_PrivacySettings_LastSeenContacts(),
			TGStr_Story_Privacy_CategoryCloseFriends(),
			TGStr_Story_Privacy_CategorySelectedContacts(), nil];
	NSArray *values = [NSArray arrayWithObjects:
			@"everyone", @"contacts", @"closeFriends", @"selected", nil];

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	for (NSString *title in titles)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:title action:title]];
	TGActionSheetAction *cancelAction = [TGActionSheetAction alloc];
	cancelAction = [cancelAction initWithTitle:TGStr_Common_Cancel()
										action:@"cancel"
										  type:TGActionSheetActionTypeCancel];
	[actions addObject:cancelAction];

	__weak TGStoryPostOptions *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_Story_Context_Privacy()
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoryPostOptions *strongSelf = weakSelf;
						 NSInteger index = [titles indexOfObject:action];
						 if (strongSelf == nil || index == NSNotFound)
							 return;
						 NSString *chosen = [values objectAtIndex:index];
						 if (![chosen isEqualToString:@"selected"]) {
							 NSArray *kept = TGStoryAudienceExceptionsAfterChange(strongSelf.privacy,
								 chosen, strongSelf.userIds);
							 strongSelf.privacy = chosen;
							 strongSelf.userIds = kept;
							 [strongSelf refreshScreen];
							 return;
						 }
						 [TGStoryContactPicker presentFrom:strongSelf
												anchorRect:[strongSelf rectForRowWithIdentifier:@"privacy"]
												anchorView:strongSelf.tableView
													 title:TGStr_Story_Privacy_CategorySelectedContacts()
											   preselected:strongSelf.userIds
													 picked:^(NSArray *userIds) {
													 TGStoryPostOptions *innerSelf = weakSelf;
													 if (innerSelf == nil || userIds.count == 0)
														 return;
													 innerSelf.privacy = @"selected";
													 innerSelf.userIds = userIds;
													 [innerSelf refreshScreen];
												 }];
					 }
						  target:self];
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:@"privacy"] inView:self.tableView];
}

- (void)changePrivacyExceptions {
	__weak TGStoryPostOptions *weakSelf = self;
	[TGStoryContactPicker presentFrom:self
						   anchorRect:[self rectForRowWithIdentifier:@"hide_from"]
						   anchorView:self.tableView
								title:TGStr_Story_Privacy_HideFrom()
						  preselected:self.userIds
							   picked:^(NSArray *userIds) {
								   TGStoryPostOptions *strongSelf = weakSelf;
								   if (strongSelf == nil)
									   return;
								   strongSelf.userIds = userIds.count ? userIds : nil;
								   [strongSelf refreshScreen];
							   }];
}

- (void)changePeriod {
	NSArray *values = [NSArray arrayWithObjects:
			[NSNumber numberWithInteger:TGStoryPeriodSixHours],
		[NSNumber numberWithInteger:TGStoryPeriodTwelveHours],
		[NSNumber numberWithInteger:TGStoryPeriodDay],
		[NSNumber numberWithInteger:TGStoryPeriodTwoDays], nil];

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	NSMutableArray *titles = [[NSMutableArray alloc] init];
	for (NSNumber *value in values) {
		NSString *title = TGStoryPeriodTitle([value integerValue]);
		[titles addObject:title];
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:title action:title]];
	}
	TGActionSheetAction *cancelAction = [TGActionSheetAction alloc];
	cancelAction = [cancelAction initWithTitle:TGStr_Common_Cancel()
										action:@"cancel"
										  type:TGActionSheetActionTypeCancel];
	[actions addObject:cancelAction];

	__weak TGStoryPostOptions *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_Story_Editor_ExpirationText()
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoryPostOptions *strongSelf = weakSelf;
						 NSInteger index = [titles indexOfObject:action];
						 if (strongSelf == nil || index == NSNotFound)
							 return;
						 NSInteger chosen = [[values objectAtIndex:index] integerValue];
						 if (chosen != TGStoryPeriodDay && !strongSelf.premium) {
							 TGAlertView *premiumAlert = [TGAlertView alloc];
							 premiumAlert = [premiumAlert initWithTitle:nil
																message:TGStr_Story_Editor_TooltipPremiumExpiration()
														  cancelButtonTitle:TGStr_Common_OK()
															  okButtonTitle:nil
															completionBlock:nil];
							 [premiumAlert show];
							 return;
						 }
						 strongSelf.period = chosen;
						 [strongSelf refreshScreen];
					 }
						  target:self];
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:@"period"] inView:self.tableView];
}

- (void)editAreas {
	if (self.onEditAreas == nil)
		return;
	__weak typeof(self) weakSelf = self;
	self.onEditAreas(^(NSArray *areas) {
		typeof(self) strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.areas = areas;
		[strongSelf refreshScreen];
	});
}

@end

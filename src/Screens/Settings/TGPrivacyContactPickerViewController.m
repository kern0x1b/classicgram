#import "TDError.h"
#import "TGClient+Contacts.h"
#import "TGPrivacyViewController.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGSessionsViewController.h"
#import "TGPasscodeLock.h"
#import "TGSecurityStepViewController.h"
#import "TGTableRow.h"

#import "TGPrivacyContactPickerViewController.h"
#import "TGPrivacyContactPickerScreen.h"
#import "TGPrivacyContactPickerData.h"

@interface TGPrivacyContactPickerViewController () <TGPrivacyContactPickerScreenSource>
@property (nonatomic, strong) NSArray *contacts;
@property (nonatomic, strong) NSMutableArray *chosen;
@property (nonatomic, copy) TGPrivacyPickerBlock completion;
@property (nonatomic, copy) NSString *screenTitle;
@end

@implementation TGPrivacyContactPickerViewController

- (instancetype)initWithTitle:(NSString *)title
					 selected:(NSArray *)selected
				   completion:(TGPrivacyPickerBlock)completion {
	__block __weak TGPrivacyContactPickerViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPrivacyContactPickerScreenBuild(source); } style:TGPrivacyContactPickerScreenStyle()];
	if (self) {
		source = self;
		_screenTitle = [title copy];
		_chosen = selected ? [selected mutableCopy] : [NSMutableArray array];
		_completion = [completion copy];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	UIButton *button = [TGIcons headerButtonWithTitle:TGStr_Common_Done() bold:YES
											   target:self
											   action:@selector(done)];
	self.navigationItem.rightBarButtonItem =
		[[UIBarButtonItem alloc] initWithCustomView:button];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] contactsWithCompletion:^(NSArray *users, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.contacts = [users isKindOfClass:[NSArray class]] ? users : nil;
		[strongSelf refreshScreen];
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)done {
	TGPrivacyPickerBlock completion = self.completion;
	self.completion = nil;
	if (completion)
		completion([NSArray arrayWithArray:self.chosen]);
	[self.navigationController popViewControllerAnimated:YES];
}

- (NSArray *)contactRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.contacts.count];
	__weak typeof(self) weakSelf = self;
	NSInteger index = 0;
	for (NSDictionary *user in self.contacts) {
		NSString *identifier = [NSString stringWithFormat:@"contact_%ld", (long)index];
		index++;
		NSNumber *userId = [user[@"id"] isKindOfClass:NSNumber.class] ? user[@"id"] : nil;
		TGPrivacyContactPickerData *data = [TGPrivacyContactPickerData dataFromUser:user chosen:self.chosen];
		TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier height:44 data:data];
		if (userId)
			row = [row tappedWith:^{
				[weakSelf toggleUserId:userId];
			}];
		[rows addObject:row];
	}
	return rows;
}

- (void)toggleUserId:(NSNumber *)userId {
	if ([self.chosen containsObject:userId])
		[self.chosen removeObject:userId];
	else
		[self.chosen addObject:userId];
	[self refreshScreen];
}

@end

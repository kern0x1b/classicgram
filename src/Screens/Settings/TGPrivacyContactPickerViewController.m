#import "TDUser.h"
#import "TDError.h"
#import "TGContactsService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGIcons.h"

#import "TGPrivacyContactPickerViewController.h"
#import "TGPrivacyContactPickerListBridge.h"
#import "TGPrivacyContactPickerModels.h"
#import "TGPrivacyContactFields.h"

@interface TGPrivacyContactPickerViewController () <TGPrivacyContactPickerListHandler>
@property (nonatomic, strong) TGPrivacyContactPickerListBridge *list;
@property (nonatomic, strong) NSMutableArray *chosen;
@property (nonatomic, copy) TGPrivacyPickerBlock completion;
@property (nonatomic, copy) NSString *screenTitle;
@end

@implementation TGPrivacyContactPickerViewController

- (instancetype)initWithTitle:(NSString *)title
					 selected:(NSArray *)selected
				   completion:(TGPrivacyPickerBlock)completion {
	TGPrivacyContactPickerListBridge *list = [[TGPrivacyContactPickerListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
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

- (void)loadModelsWithCompletion:(void (^)(TGPrivacyContactPickerModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGContactsService contactsWithCompletion:^(NSArray *users, __unused TDError *error) {
		if (!weakSelf)
			return;
		TGPrivacyContactPickerModels *container = [[TGPrivacyContactPickerModels alloc] init];
		container.models = [users isKindOfClass:[NSArray class]] ? users : nil;
		completion(container, nil);
	}];
}

- (BOOL)isSelectedModel:(TDUser *)model {
	return TGPrivacyContactChosen(model, self.chosen);
}

- (void)selectModel:(TDUser *)model {
	NSNumber *userId = @(model.identifier);
	if ([self.chosen containsObject:userId])
		[self.chosen removeObject:userId];
	else
		[self.chosen addObject:userId];
	[self refreshScreen];
}

@end

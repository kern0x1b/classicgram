#import "TGNewContactViewController.h"
#import "TGNewContactDataSource.h"
#import "TGNewContactHeaderView.h"
#import "TGNewContactScreen.h"
#import "TGTheme.h"

@interface TGNewContactViewController ()

@property (nonatomic, strong) TGNewContactDataSource *source;
@property (nonatomic, strong) TGNewContactHeaderView *headerView;
@property (nonatomic, assign) BOOL didFocusNameField;

@end

@implementation TGNewContactViewController

- (instancetype)init {
	TGNewContactDataSource *source = [[TGNewContactDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGNewContactScreenBuild(source); } style:TGNewContactScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];

	TGNewContactDataSource *source = self.source;
	TGNewContactHeaderView *header = [[TGNewContactHeaderView alloc]
		initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, TGNewContactHeaderHeight)];
	header.showsPhoto = !self.editingExistingContact && self.peerUserId == 0;
	header.firstNameField.text = self.prefillFirstName ?: @"";
	header.lastNameField.text = self.prefillLastName ?: @"";
	header.photoTapped = ^{
		[source addPhotoPressed];
	};
	header.nameChanged = ^{
		[source formDidChange];
	};
	self.headerView = header;
	source.headerView = header;
	self.tableView.tableHeaderView = header;

	[source reload];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGFloat width = self.tableView.bounds.size.width;
	if (self.headerView && fabs(self.headerView.frame.size.width - width) > 0.5f) {
		self.headerView.frame = CGRectMake(0, 0, width, TGNewContactHeaderHeight);
		self.tableView.tableHeaderView = self.headerView;
	}
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	if (self.didFocusNameField)
		return;
	self.didFocusNameField = YES;
	[self.headerView.firstNameField becomeFirstResponder];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self.view endEditing:YES];
}

@end

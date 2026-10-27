#import "TGPhoneLabelViewController.h"
#import "TGPhoneLabelScreen.h"
#import "TGTableRow.h"
#import "TGTableScreenController.h"
#import "TGTheme.h"

@interface TGPhoneLabelDataSource : NSObject <TGPhoneLabelScreenSource>

@property (nonatomic, strong) NSArray *labels;
@property (nonatomic, copy) NSString *selected;
@property (nonatomic, copy) void (^onPick)(NSString *label);
@property (nonatomic, weak) TGPhoneLabelViewController *controller;

@end

@implementation TGPhoneLabelDataSource

- (NSArray *)labelRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (NSString *label in self.labels) {
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[@"label." stringByAppendingString:label]
													   title:label
													  detail:nil
													copyable:NO];
		row = [[row checkedWhen:[label isEqualToString:self.selected]] tappedWith:^{
			if (weakSelf.onPick)
				weakSelf.onPick(label);
		}];
		[rows addObject:row];
	}
	return rows;
}

- (void)cancelTapped {
	UIViewController *presenter = self.controller.navigationController.presentingViewController;
	[presenter dismissViewControllerAnimated:YES completion:nil];
}

@end

@interface TGPhoneLabelViewController ()

@property (nonatomic, strong) TGPhoneLabelDataSource *source;

@end

@implementation TGPhoneLabelViewController

- (instancetype)initWithLabels:(NSArray *)labels
					  selected:(NSString *)selected
						onPick:(void (^)(NSString *label))onPick {
	TGPhoneLabelDataSource *source = [[TGPhoneLabelDataSource alloc] init];
	source.labels = labels;
	source.selected = selected;
	source.onPick = onPick;
	self = [super initWithBuilder:^{ return TGPhoneLabelScreenBuild(source); } style:TGPhoneLabelScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

@end

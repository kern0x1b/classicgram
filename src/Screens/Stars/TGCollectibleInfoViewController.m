#import "TGCollectibleInfoViewController.h"
#import "TDLib.h"
#import "TGCollectibleInfoDataSource.h"
#import "TGCollectibleInfoScreen.h"

@interface TGCollectibleInfoViewController ()
@property (nonatomic, strong) TGCollectibleInfoDataSource *source;
@end

@implementation TGCollectibleInfoViewController

- (instancetype)initWithUsername:(NSString *)username {
	return [self initWithCollectibleType:[[TDCollectibleItemTypeUsername alloc] initWithUsername:username]
								   title:[@"@" stringByAppendingString:username]];
}

- (instancetype)initWithCollectibleType:(TDCollectibleItemType *)type title:(NSString *)title {
	TGCollectibleInfoDataSource *source = [[TGCollectibleInfoDataSource alloc] initWithCollectibleType:type title:title];
	self = [super initWithBuilder:^{ return TGCollectibleInfoScreenBuild(source); } style:TGCollectibleInfoScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self.source load];
}

@end

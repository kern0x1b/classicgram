#import "TGGiftValueInfoViewController.h"
#import "TGGiftValueInfoListBridge.h"
#import "TGGiftValueInfoModels.h"
#import "TGWebViewController.h"

@interface TGGiftValueInfoViewController () <TGGiftValueInfoListHandler>
@property (nonatomic, strong) TGGiftValueInfoListBridge *list;
@property (nonatomic, copy) NSArray *rows;
@property (nonatomic, copy) NSString *fragmentUrl;
@end

@implementation TGGiftValueInfoViewController

- (instancetype)initWithRows:(NSArray *)rows fragmentUrl:(NSString *)fragmentUrl {
	TGGiftValueInfoListBridge *list = [[TGGiftValueInfoListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_rows = [rows copy];
		_fragmentUrl = [fragmentUrl copy];
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGGiftValueInfoModels *container, NSError *error))completion {
	TGGiftValueInfoModels *container = [[TGGiftValueInfoModels alloc] init];
	container.models = self.rows;
	completion(container, nil);
}

- (void)selectModel:(NSArray *)model {
	if (self.fragmentUrl.length)
		[TGWebViewController openURLString:self.fragmentUrl fromViewController:self];
}

@end

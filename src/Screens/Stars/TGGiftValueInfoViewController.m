#import "TGGiftValueInfoViewController.h"
#import "TGGiftValueInfoListBridge.h"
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

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	completion(self.rows, nil);
}

- (void)selectModel:(NSArray *)model {
	if (self.fragmentUrl.length)
		[TGWebViewController openURLString:self.fragmentUrl fromViewController:self];
}

@end

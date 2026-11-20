#import "TGCollectibleInfoViewController.h"
#import "TGCollectibleInfoScreenBridge.h"
#import "TDLib.h"

@interface TGCollectibleInfoViewController ()

@property (nonatomic, strong) TGCollectibleInfoScreenBridge *infoBridge;

@end

@implementation TGCollectibleInfoViewController

- (instancetype)initWithUsername:(NSString *)username {
	return [self initWithCollectibleType:[[TDCollectibleItemTypeUsername alloc] initWithUsername:username]
								   title:[@"@" stringByAppendingString:username]];
}

- (instancetype)initWithCollectibleType:(TDCollectibleItemType *)type title:(NSString *)title {
	TGCollectibleInfoScreenBridge *bridge = [[TGCollectibleInfoScreenBridge alloc] initWithCollectibleType:type title:title];
	self = [super initWithBridge:bridge];
	if (self) {
		self.infoBridge = bridge;
		bridge.controller = self;
	}
	return self;
}

@end

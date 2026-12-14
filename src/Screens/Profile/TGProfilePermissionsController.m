#import "TDLib.h"
#import "TGProfilePermissionsController.h"
#import "TGGroupPermissionsListBridge.h"
#import "TGGroupPermissionsModels.h"
#import "TGGroupService.h"

@interface TGProfilePermissionsController () <TGGroupPermissionsListHandler>
@property (nonatomic, strong) TGGroupPermissionsListBridge *list;
@property (nonatomic, strong) NSMutableDictionary *permissions;
@end

@implementation TGProfilePermissionsController

- (instancetype)init {
	TGGroupPermissionsListBridge *list = [[TGGroupPermissionsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.permissions = [NSMutableDictionary dictionary];
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGGroupPermissionsModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGGroupService permissionsForChat:self.chatId completion:^(TDChatPermissions *permissions, TDError *error) {
		TGProfilePermissionsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			completion(nil, [NSError errorWithDomain:@"TGProfilePermissions" code:error.code userInfo:nil]);
			return;
		}
		strongSelf.permissions = [[permissions flagDictionary] mutableCopy];
		NSMutableArray *models = [NSMutableArray array];
		for (NSString *flag in [TDChatPermissions flagNames])
			[models addObject:@{@"key" : flag}];
		TGGroupPermissionsModels *container = [[TGGroupPermissionsModels alloc] init];
		container.models = models;
		completion(container, nil);
	}];
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	return [self.permissions[model[@"key"]] boolValue];
}

- (void)setModel:(NSDictionary *)model on:(BOOL)on {
	self.permissions[model[@"key"]] = @(on);
}

- (void)commit:(void (^)(NSError *error))completion {
	[TGGroupService setPermissions:[TDChatPermissions objectWithFlags:self.permissions]
						   forChat:self.chatId
						completion:^(TDError *error) {
							completion(error ? [NSError errorWithDomain:@"TGProfilePermissions" code:error.code userInfo:nil] : nil);
						}];
}

@end

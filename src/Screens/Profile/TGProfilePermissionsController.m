#import "TDLib.h"
#import "TGProfilePermissionsController.h"
#import "TGGroupPermissionsListBridge.h"
#import "TGGroupPermissionsModels.h"
#import "TGGroupService.h"

@interface TGProfilePermissionsController () <TGGroupPermissionsListHandler>
@property (nonatomic, strong) TGGroupPermissionsListBridge *list;
@property (nonatomic, strong) TDChatPermissions *permissions;
@end

@implementation TGProfilePermissionsController

- (instancetype)init {
	TGGroupPermissionsListBridge *list = [[TGGroupPermissionsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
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
		strongSelf.permissions = permissions;
		NSMutableArray *models = [NSMutableArray array];
<<<<<<< HEAD
		for (NSInteger flag = 0; flag < TDChatPermissionsFlagCount; flag++)
			[models addObject:@{@"key" : [TDChatPermissions nameOfFlag:(TDChatPermissionsFlag)flag], @"flag" : @(flag)}];
		completion(models, nil);
=======
		for (NSString *flag in [TDChatPermissions flagNames])
			[models addObject:@{@"key" : flag}];
		TGGroupPermissionsModels *container = [[TGGroupPermissionsModels alloc] init];
		container.models = models;
		completion(container, nil);
>>>>>>> 609beca2a1f4a5b08b2b4bd0bee7c98262b3b874
	}];
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	NSNumber *flag = model[@"flag"];
	return [flag isKindOfClass:[NSNumber class]] && [self.permissions valueOfFlag:(TDChatPermissionsFlag)flag.integerValue];
}

- (void)setModel:(NSDictionary *)model on:(BOOL)on {
	NSNumber *flag = model[@"flag"];
	if (![flag isKindOfClass:[NSNumber class]] || !self.permissions)
		return;
	self.permissions = [self.permissions objectBySettingFlag:(TDChatPermissionsFlag)flag.integerValue to:on];
}

- (void)commit:(void (^)(NSError *error))completion {
	if (!self.permissions) {
		completion([NSError errorWithDomain:@"TGProfilePermissions" code:-1 userInfo:nil]);
		return;
	}
	[TGGroupService setPermissions:self.permissions
						   forChat:self.chatId
						completion:^(TDError *error) {
							completion(error ? [NSError errorWithDomain:@"TGProfilePermissions" code:error.code userInfo:nil] : nil);
						}];
}

@end

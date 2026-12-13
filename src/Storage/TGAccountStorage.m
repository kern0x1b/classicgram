#import "TGAccountStorage.h"
#import "TGAccountManager.h"
#import "TGDiskCache.h"
#import "TGAccountStorageLocation.h"

@implementation TGAccountStorage

+ (instancetype)shared {
	static TGAccountStorage *instance = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		instance = [[TGAccountStorage alloc] init];
	});
	return instance;
}

+ (TGAccountStorageLocation *)locationForSlot:(NSInteger)slot {
	NSString *scope = [TGAccountManager scopeForSlot:slot];
	return [[TGAccountStorageLocation alloc] initWithScope:scope
										 databaseDirectory:[TGDiskCache databaseDirectoryForScope:scope]];
}

- (TGAccountStorageLocation *)currentAccountStorageLocation {
	return [TGAccountStorage locationForSlot:[TGAccountManager shared].currentSlot];
}

- (NSString *)defaultsKey:(NSString *)base {
	return [TGAccountManager defaultsKey:base];
}

- (BOOL)isAddingAccount {
	return [TGAccountManager shared].addingAccount;
}

- (void)rememberCurrentAccount {
	[[TGAccountManager shared] rememberCurrentAccount];
}

- (void)discardDatabaseForScope:(NSString *)scope {
	[TGDiskCache discardDatabaseForScope:scope];
}

- (void)clearImageCacheUnlessAddingAccount {
	if (![TGAccountManager shared].addingAccount)
		[TGDiskCache clearImages];
}

- (NSString *)snapshotPathForName:(NSString *)name {
	return [TGDiskCache snapshotPathForName:name];
}

- (BOOL)writeProtectedData:(NSData *)data toPath:(NSString *)path {
	return [TGDiskCache writeData:data toProtectedPath:path];
}

@end

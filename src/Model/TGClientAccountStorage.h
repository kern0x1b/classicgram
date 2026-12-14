#import <Foundation/Foundation.h>

@class TGAccountStorageLocation;

@protocol TGClientAccountStorage <NSObject>

- (TGAccountStorageLocation *)currentAccountStorageLocation;
- (NSString *)defaultsKey:(NSString *)base;
- (void)rememberCurrentAccount;
- (void)discardDatabaseForScope:(NSString *)scope;
- (void)clearImageCacheUnlessAddingAccount;
- (NSString *)snapshotPathForName:(NSString *)name;
- (BOOL)writeProtectedData:(NSData *)data toPath:(NSString *)path;

@end

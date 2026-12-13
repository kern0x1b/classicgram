#import <Foundation/Foundation.h>

@class TGAccountStorageLocation;

// What the TDLib client needs from the storage layer, answered synchronously. App injects the
// implementation into the client, so the client never looks up its account or its directories.
@protocol TGClientAccountStorage <NSObject>

- (TGAccountStorageLocation *)currentAccountStorageLocation;
- (NSString *)defaultsKey:(NSString *)base;
- (BOOL)isAddingAccount;
- (void)rememberCurrentAccount;
- (void)discardDatabaseForScope:(NSString *)scope;
- (void)clearImageCacheUnlessAddingAccount;
- (NSString *)snapshotPathForName:(NSString *)name;
- (BOOL)writeProtectedData:(NSData *)data toPath:(NSString *)path;

@end

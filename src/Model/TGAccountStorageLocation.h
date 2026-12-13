#import <Foundation/Foundation.h>

// Where one account keeps its TDLib database. The scope is nil for the primary account.
@interface TGAccountStorageLocation : NSObject

- (instancetype)initWithScope:(nullable NSString *)scope databaseDirectory:(NSString *)databaseDirectory;

@property (nonatomic, readonly, copy, nullable) NSString *scope;
@property (nonatomic, readonly, copy) NSString *databaseDirectory;

@end

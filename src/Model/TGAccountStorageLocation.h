#import <Foundation/Foundation.h>

@interface TGAccountStorageLocation : NSObject

- (instancetype)initWithScope:(nullable NSString *)scope databaseDirectory:(NSString *)databaseDirectory;

@property (nonatomic, readonly, copy, nullable) NSString *scope;
@property (nonatomic, readonly, copy) NSString *databaseDirectory;

@end

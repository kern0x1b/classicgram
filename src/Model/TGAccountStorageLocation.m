#import "TGAccountStorageLocation.h"

@implementation TGAccountStorageLocation

- (instancetype)initWithScope:(NSString *)scope databaseDirectory:(NSString *)databaseDirectory {
	if (!(self = [super init]))
		return nil;
	_scope = [scope copy];
	_databaseDirectory = [databaseDirectory copy];
	return self;
}

@end

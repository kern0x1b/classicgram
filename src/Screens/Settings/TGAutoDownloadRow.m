#import "TGAutoDownloadRow.h"
#import "TGAutoDownloadPresets.h"
#import "TGAutoDownloadSettings.h"

@implementation TGAutoDownloadRow

- (instancetype)initWithKind:(TDNetworkTypeKind)kind {
	self = [super init];
	if (self) {
		_networkKind = kind;
		_network = TGAutoDownloadNetworkNameForKind(kind);
		_title = [TGAutoDownloadPresets titleForNetwork:kind];
		_detail = [TGAutoDownloadPresets detailForNetwork:kind];
	}
	return self;
}

+ (NSArray *)rowsForNetworkKinds:(NSArray *)kinds {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:kinds.count];
	for (NSNumber *kind in kinds)
		[rows addObject:[[TGAutoDownloadRow alloc] initWithKind:(TDNetworkTypeKind)kind.integerValue]];
	return rows;
}

@end

#import <Foundation/Foundation.h>
#import "TDNetworkType.h"

@interface TGAutoDownloadRow : NSObject

@property (nonatomic, assign, readonly) TDNetworkTypeKind networkKind;
@property (nonatomic, copy, readonly) NSString *network;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *detail;

+ (NSArray *)rowsForNetworkKinds:(NSArray *)kinds;

@end

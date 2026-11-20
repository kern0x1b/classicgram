#import <Foundation/Foundation.h>

@interface TGDataRowModel : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, assign) BOOL isTopPeers;
@property (nonatomic, assign) BOOL isReset;

@end

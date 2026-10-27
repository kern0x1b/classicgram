#import <Foundation/Foundation.h>

@interface TGTableBarItem : NSObject

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) dispatch_block_t action;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL hidden;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, assign) BOOL bold;

+ (instancetype)barItem;

@end

#import <UIKit/UIKit.h>
#import "TDLib.h"

@interface TGSavedRow : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, strong) id rowData;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, assign) NSInteger height;
@property (nonatomic, strong) TDSavedMessagesTopic *topic;
@property (nonatomic, assign) int64_t messageId;

@end

#import <Foundation/Foundation.h>

@class TGCallHistoryGroup;
@class UIImage;

@interface TGCallsRowModel : NSObject

@property (nonatomic, strong, readonly) TGCallHistoryGroup *group;
@property (nonatomic, strong) UIImage *photo;
@property (nonatomic, assign, readonly) int64_t userId;

+ (instancetype)modelWithGroup:(TGCallHistoryGroup *)group photo:(UIImage *)photo;

@end

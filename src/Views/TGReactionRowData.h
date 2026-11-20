#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGReactionRowData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *emoji;
@property (nonatomic, assign) int64_t senderId;
@property (nonatomic, strong) UIImage *photo;

+ (instancetype)dataWithName:(NSString *)name emoji:(NSString *)emoji senderId:(int64_t)senderId photo:(UIImage *)photo;

@end

#import <Foundation/Foundation.h>

@class TGStarsRowData;

@interface TGStarsRowModel : NSObject

@property (nonatomic, strong, readonly) TGStarsRowData *slot;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, assign, readonly) long long height;
@property (nonatomic, assign, readonly) long long index;
@property (nonatomic, assign, readonly) BOOL enabled;
@property (nonatomic, assign, readonly) BOOL disabled;
@property (nonatomic, assign, readonly) BOOL disclosure;
@property (nonatomic, assign, readonly) BOOL destructive;

+ (instancetype)modelWithSlot:(TGStarsRowData *)slot height:(NSInteger)height index:(NSInteger)index enabled:(BOOL)enabled;
+ (instancetype)modelWithTitle:(NSString *)title index:(NSInteger)index destructive:(BOOL)destructive;

@end

#import <Foundation/Foundation.h>

@interface TGTableOption : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, assign, readonly) NSInteger value;

+ (instancetype)optionWithTitle:(NSString *)title value:(NSInteger)value;

@end

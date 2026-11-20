#import <Foundation/Foundation.h>

@interface TGBusinessHoursRowModel : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, assign, readonly) BOOL isDay;
@property (nonatomic, assign, readonly) BOOL isField;
@property (nonatomic, assign, readonly) BOOL isPicker;
@property (nonatomic, assign, readonly) BOOL interactive;
@property (nonatomic, assign, readonly) BOOL plainDay;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *detail;
@property (nonatomic, assign, readonly) BOOL open;
@property (nonatomic, assign, readonly) NSInteger dayIndex;
@property (nonatomic, assign, readonly) NSInteger field;
@property (nonatomic, assign, readonly) NSInteger minute;

+ (instancetype)dayWithIndex:(NSInteger)index title:(NSString *)title detail:(NSString *)detail open:(BOOL)open interactive:(BOOL)interactive;
+ (instancetype)fieldWithDay:(NSInteger)day field:(NSInteger)field title:(NSString *)title detail:(NSString *)detail minute:(NSInteger)minute;
+ (instancetype)pickerWithDay:(NSInteger)day field:(NSInteger)field minute:(NSInteger)minute;

@end

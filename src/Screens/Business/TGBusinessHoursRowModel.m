#import "TGBusinessHoursRowModel.h"

@interface TGBusinessHoursRowModel ()

@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, assign, readwrite) BOOL isDay;
@property (nonatomic, assign, readwrite) BOOL isField;
@property (nonatomic, assign, readwrite) BOOL isPicker;
@property (nonatomic, assign, readwrite) BOOL interactive;
@property (nonatomic, assign, readwrite) BOOL plainDay;
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSString *detail;
@property (nonatomic, assign, readwrite) BOOL open;
@property (nonatomic, assign, readwrite) NSInteger dayIndex;
@property (nonatomic, assign, readwrite) NSInteger field;
@property (nonatomic, assign, readwrite) NSInteger minute;

@end

@implementation TGBusinessHoursRowModel

+ (instancetype)dayWithIndex:(NSInteger)index title:(NSString *)title detail:(NSString *)detail open:(BOOL)open interactive:(BOOL)interactive {
	TGBusinessHoursRowModel *model = [[self alloc] init];
	model.identifier = [NSString stringWithFormat:@"day_%ld", (long)index];
	model.isDay = YES;
	model.title = title;
	model.detail = detail;
	model.open = open;
	model.interactive = interactive;
	model.plainDay = !interactive;
	model.dayIndex = index;
	return model;
}

+ (instancetype)fieldWithDay:(NSInteger)day field:(NSInteger)field title:(NSString *)title detail:(NSString *)detail minute:(NSInteger)minute {
	TGBusinessHoursRowModel *model = [[self alloc] init];
	model.identifier = [NSString stringWithFormat:@"field_%ld_%ld", (long)day, (long)field];
	model.isField = YES;
	model.title = title;
	model.detail = detail;
	model.dayIndex = day;
	model.field = field;
	model.minute = minute;
	return model;
}

+ (instancetype)pickerWithDay:(NSInteger)day field:(NSInteger)field minute:(NSInteger)minute {
	TGBusinessHoursRowModel *model = [[self alloc] init];
	model.identifier = [NSString stringWithFormat:@"picker_%ld_%ld", (long)day, (long)field];
	model.isPicker = YES;
	model.dayIndex = day;
	model.field = field;
	model.minute = minute;
	return model;
}

@end

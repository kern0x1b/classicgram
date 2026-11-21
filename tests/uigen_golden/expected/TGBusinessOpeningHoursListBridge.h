#import <Foundation/Foundation.h>
#import "TGBusinessOpeningHoursBridge.h"

@class TGBusinessHoursRowModel;

@protocol TGBusinessOpeningHoursListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGBusinessHoursRowModel *)model;
- (void)setModel:(TGBusinessHoursRowModel *)model on:(BOOL)on;
- (void)changeModel:(TGBusinessHoursRowModel *)model value:(NSInteger)value;
- (NSString *)timeZoneId;
- (NSString *)footerText;
- (BOOL)editable;
- (BOOL)readOnly;
- (BOOL)saveEnabled;
- (void)openTimeZonePicker;
- (void)save;

@end

@interface TGBusinessOpeningHoursListItem : NSObject <TGBusinessOpeningHoursItem>

@property (nonatomic, assign) NSInteger dayIndex;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) NSInteger field;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL interactive;
@property (nonatomic, assign) BOOL isDay;
@property (nonatomic, assign) BOOL isField;
@property (nonatomic, assign) BOOL isPicker;
@property (nonatomic, assign) NSInteger minute;
@property (nonatomic, assign) BOOL open;
@property (nonatomic, assign) BOOL plainDay;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGBusinessHoursRowModel *model;

@end

@interface TGBusinessOpeningHoursListBridge : NSObject <TGBusinessOpeningHoursBridge>

@property (nonatomic, weak) id<TGBusinessOpeningHoursListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

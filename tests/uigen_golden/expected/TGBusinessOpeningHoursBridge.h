#import <Foundation/Foundation.h>
#import "TGBusinessOpeningHoursContent.h"

@protocol TGBusinessOpeningHoursItem <NSObject>

@property (nonatomic, readonly, assign) NSInteger dayIndex;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) NSInteger field;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL interactive;
@property (nonatomic, readonly, assign) BOOL isDay;
@property (nonatomic, readonly, assign) BOOL isField;
@property (nonatomic, readonly, assign) BOOL isPicker;
@property (nonatomic, readonly, assign) NSInteger minute;
@property (nonatomic, readonly, assign) BOOL open;
@property (nonatomic, readonly, assign) BOOL plainDay;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGBusinessOpeningHoursBridge <NSObject>

- (TGBusinessOpeningHoursContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)timeZoneId;
- (NSString *)footerText;
- (BOOL)editable;
- (BOOL)readOnly;
- (BOOL)saveEnabled;
- (void)openTimeZonePicker;
- (void)save;
- (void)selectItem:(id<TGBusinessOpeningHoursItem>)item;
- (void)toggleItem:(id<TGBusinessOpeningHoursItem>)item on:(BOOL)on;
- (void)changeItem:(id<TGBusinessOpeningHoursItem>)item value:(NSInteger)value;

@end

#import <Foundation/Foundation.h>
#import "TGBusinessMessageBridge.h"

@class TGBusinessMessageEnabledModel;

@class TGBusinessMessageMessageModel;

@class TGBusinessMessageRecipientsModel;

@class TGBusinessMessageScheduleModel;

@protocol TGBusinessMessageListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)setEnabledModel:(TGBusinessMessageEnabledModel *)model on:(BOOL)on;
- (void)selectMessageModel:(TGBusinessMessageMessageModel *)model;
- (void)setRecipientsModel:(TGBusinessMessageRecipientsModel *)model on:(BOOL)on;
- (void)selectScheduleModel:(TGBusinessMessageScheduleModel *)model;
- (void)setScheduleModel:(TGBusinessMessageScheduleModel *)model on:(BOOL)on;
- (NSString *)screenTitle;
- (NSInteger)kind;
- (BOOL)canSave;
- (BOOL)loaded;
- (BOOL)loadFailed;
- (NSString *)enabledFooter;
- (NSString *)messageHeader;
- (NSString *)scheduleHeader;
- (void)save;

@end

@interface TGBusinessMessageListItem : NSObject <TGBusinessMessageItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, assign) BOOL isValue;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGBusinessMessageListBridge : NSObject <TGBusinessMessageBridge>

@property (nonatomic, weak) id<TGBusinessMessageListHandler> handler;
@property (nonatomic, copy) NSArray *enabledModels;
@property (nonatomic, copy) NSArray *messageModels;
@property (nonatomic, copy) NSArray *recipientsModels;
@property (nonatomic, copy) NSArray *scheduleModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

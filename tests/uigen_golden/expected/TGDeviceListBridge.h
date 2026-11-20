#import <Foundation/Foundation.h>
#import "TGDeviceBridge.h"

@class NSDictionary;

@protocol TGDeviceListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)modelName;
- (NSString *)machine;
- (NSString *)chipAndMemory;
- (NSString *)screenText;
- (NSString *)systemVersion;
- (NSString *)freeSpaceText;
- (NSString *)tierName;
- (NSString *)featuresFooter;

@end

@interface TGDeviceListItem : NSObject <TGDeviceItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGDeviceListBridge : NSObject <TGDeviceBridge>

@property (nonatomic, weak) id<TGDeviceListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

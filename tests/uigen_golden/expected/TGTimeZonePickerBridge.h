#import <Foundation/Foundation.h>
#import "TGTimeZonePickerContent.h"

@protocol TGTimeZonePickerItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *zoneId;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGTimeZonePickerBridge <NSObject>

- (TGTimeZonePickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;

@end

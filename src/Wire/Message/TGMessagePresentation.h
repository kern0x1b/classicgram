#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDMessage;
@class TDMessageCall;
@class TDMessageGroupCall;

NSString *TGServiceCallTitle(TDMessageCall *call, BOOL mine);
NSString *TGServiceGroupCallTitle(TDMessageGroupCall *call, BOOL mine);

@interface TGMessagePresentation : NSObject

@property (nonatomic, readonly) TDMessage *message;
@property (nonatomic, readonly, copy) NSDictionary *flat;
@property (nonatomic, readonly, nullable) NSString *callTitle;
@property (nonatomic, readonly) NSInteger callDuration;

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat;
+ (nullable instancetype)presentationOfFlat:(nullable NSDictionary *)flat;

@end

NS_ASSUME_NONNULL_END

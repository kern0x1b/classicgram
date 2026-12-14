#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDError;
@class TDMessage;
@class TGMessagePresentation;

CLLocationAccuracy TGLocationHundredMeters(void);
CLLocationDistance TGLocationDistanceFilterNone(void);
void TGLocationSetAllowsBackgroundUpdates(CLLocationManager *manager, BOOL allowed);

@interface TGLiveLocationService : NSObject <CLLocationManagerDelegate>

+ (instancetype)shared;

- (int64_t)activeMessageIdInChat:(int64_t)chatId;

- (BOOL)hasActiveShares;

- (void)startSharingInChat:(int64_t)chatId
				  latitude:(double)latitude
				 longitude:(double)longitude
				   heading:(NSInteger)heading
				  accuracy:(double)accuracy
					period:(NSInteger)period
				   replyTo:(int64_t)replyToId
				completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

- (void)stopSharingInChat:(int64_t)chatId
			   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)adoptOwnActiveShareInChat:(int64_t)chatId fromMessages:(NSArray<TGMessagePresentation *> *)messages;

- (void)replaceMessageIdInChat:(int64_t)chatId
				  oldMessageId:(int64_t)oldMessageId
				  newMessageId:(int64_t)newMessageId;

- (void)setCountdownWatched:(BOOL)watched forChat:(int64_t)chatId;

@end

NS_ASSUME_NONNULL_END

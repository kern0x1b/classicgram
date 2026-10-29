#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDMessage;
@class TDMessageCall;
@class TDLocation;
@class TDMessageGroupCall;
@class TGFlattenContext;

NSString *TGServiceCallTitle(TDMessageCall *call, BOOL mine);
NSString *TGServiceGroupCallTitle(TDMessageGroupCall *call, BOOL mine);

@interface TGMessagePresentation : NSObject

@property (nonatomic, readonly) TDMessage *message;
@property (nonatomic, readonly, copy) NSDictionary *flat;
@property (nonatomic, readonly, nullable) NSString *callTitle;
@property (nonatomic, readonly) NSInteger callDuration;
@property (nonatomic, readonly) NSTimeInterval destructAt;
@property (nonatomic, readonly) NSInteger livePeriod;
@property (nonatomic, readonly) NSTimeInterval liveExpiresAt;
@property (nonatomic, readonly, nullable) NSString *checklistTitle;
@property (nonatomic, readonly) BOOL checklistCanAdd;
@property (nonatomic, readonly) BOOL checklistCanMark;
@property (nonatomic, readonly) BOOL checklistOthersCanAdd;
@property (nonatomic, readonly) BOOL checklistOthersCanMark;
@property (nonatomic, readonly, nullable) NSArray *checklistTasks;
@property (nonatomic, readonly) BOOL hasSpoiler;
@property (nonatomic, readonly, nullable) NSString *restrictionReason;
@property (nonatomic, readonly, nullable) NSDictionary *minithumbnail;
@property (nonatomic, readonly, nullable) TDLocation *location;
@property (nonatomic, readonly) NSString *albumId;
@property (nonatomic, readonly) int64_t effectId;
@property (nonatomic, readonly) NSArray *commentReplierIds;
@property (nonatomic, readonly) NSString *giftCode;
@property (nonatomic, readonly, nullable) NSDictionary *linkPreviewOptions;
@property (nonatomic, readonly) NSString *factCheckText;

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat context:(TGFlattenContext *)context;
+ (nullable instancetype)presentationOfFlat:(nullable NSDictionary *)flat context:(TGFlattenContext *)context;

@end

NS_ASSUME_NONNULL_END

#import <Foundation/Foundation.h>

@class TDBusinessAwayMessageSchedule;
@class TDBusinessAwayMessageSettings;
@class TDBusinessBotRights;
@class TDBusinessConnectedBot;
@class TDBusinessGreetingMessageSettings;
@class TDBusinessLocation;
@class TDBusinessOpeningHours;
@class TDBusinessRecipients;
@class TDInputBusinessStartPage;
@class TDInputFile;
@class TDSticker;

NS_ASSUME_NONNULL_BEGIN

TDBusinessRecipients *_Nullable TGBusinessRecipientsInput(NSDictionary *_Nullable recipients);
TDBusinessBotRights *_Nullable TGBusinessRightsInput(NSDictionary *_Nullable rights);
TDBusinessAwayMessageSchedule *_Nullable TGBusinessAwayScheduleInput(NSDictionary *settings);
TDBusinessOpeningHours *_Nullable TGBusinessOpeningHoursInput(NSString *timeZoneId, NSArray *days);
TDInputFile *_Nullable TGBusinessStartPageStickerInput(TDSticker *_Nullable sticker);
TDInputBusinessStartPage *_Nullable TGBusinessStartPageInput(NSString *title, NSString *message, TDSticker *_Nullable sticker);
TDBusinessLocation *_Nullable TGBusinessLocationInput(NSString *_Nullable address, double latitude, double longitude, BOOL hasPoint);
TDBusinessGreetingMessageSettings *_Nullable TGBusinessGreetingInput(NSDictionary *_Nullable settings);
TDBusinessAwayMessageSettings *_Nullable TGBusinessAwayInput(NSDictionary *_Nullable settings);
TDBusinessConnectedBot *TGBusinessConnectedBotInput(int64_t botUserId, NSDictionary *_Nullable recipients, NSDictionary *_Nullable rights);

NS_ASSUME_NONNULL_END

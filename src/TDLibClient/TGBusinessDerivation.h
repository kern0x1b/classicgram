#import <Foundation/Foundation.h>

@class TDBusinessBotRights;
@class TDBusinessConnectedBot;
@class TDBusinessLocation;
@class TDBusinessRecipients;
@class TDInputBusinessStartPage;
@class TDInputFile;
@class TDSticker;

NS_ASSUME_NONNULL_BEGIN

TDBusinessRecipients *_Nullable TGBusinessRecipientsInput(NSDictionary *_Nullable recipients);
TDBusinessBotRights *_Nullable TGBusinessRightsInput(NSDictionary *_Nullable rights);
TDInputFile *_Nullable TGBusinessStartPageStickerInput(TDSticker *_Nullable sticker);
TDInputBusinessStartPage *_Nullable TGBusinessStartPageInput(NSString *title, NSString *message, TDSticker *_Nullable sticker);
TDBusinessLocation *_Nullable TGBusinessLocationInput(NSString *_Nullable address, double latitude, double longitude, BOOL hasPoint);
TDBusinessConnectedBot *TGBusinessConnectedBotInput(int64_t botUserId, NSDictionary *_Nullable recipients, NSDictionary *_Nullable rights);

NS_ASSUME_NONNULL_END

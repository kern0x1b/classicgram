#import <Foundation/Foundation.h>
#import "TGBusinessStartPageContent.h"

@protocol TGBusinessStartPageBridge <NSObject>

- (TGBusinessStartPageContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)saveStartPage:(NSString *)titleText messageText:(NSString *)messageText sticker:(id)sticker completion:(void (^)(NSError *error))completion;
- (BOOL)hasSticker:(id)sticker;
- (NSString *)stickerText:(id)sticker;
- (void)pickedSticker:(id)sticker;
- (void)removeSticker;
- (void)setMessageText:(NSString *)value;
- (void)setTitleText:(NSString *)value;

@end

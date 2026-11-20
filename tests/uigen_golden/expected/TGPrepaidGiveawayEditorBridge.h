#import <Foundation/Foundation.h>
#import "TGPrepaidGiveawayEditorContent.h"

@protocol TGPrepaidGiveawayEditorBridge <NSObject>

- (TGPrepaidGiveawayEditorContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)prizeTitle;
- (NSString *)prizeDetail;
- (NSString *)dateText;
- (BOOL)onlyNewMembers;
- (BOOL)publicWinners;
- (void)launchTapped;
- (void)openDatePicker;
- (void)setOnlyNewMembers:(BOOL)value;
- (void)setPublicWinners:(BOOL)value;

@end

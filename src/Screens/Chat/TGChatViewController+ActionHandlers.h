#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (ActionHandlers)
- (void)anchorSheetToView:(UIView *)view;
- (void)anchorSheetToRect:(CGRect)rect inView:(UIView *)view;
- (void)anchorSheetToRow:(NSInteger)row;
- (void)forwardWithCopy:(BOOL)asCopy removeCaptions:(BOOL)removeCaptions;
- (void)runPinOption:(NSString *)chosen;
- (void)runSuggestPostTimingOption:(NSString *)title;
- (void)reportMessages:(NSArray *)messageIds optionId:(NSData *)optionId;
- (void)reportMessages:(NSArray *)messageIds optionId:(NSData *)optionId text:(NSString *)text;
- (void)runModerationAction:(NSString *)action;
- (void)performModerationAction:(NSString *)action;
- (BOOL)aiPremiumRequiredFor:(NSString *)errorMessage;
- (void)deleteMessage:(TGMessagePresentation *)m forEveryone:(BOOL)forEveryone;
- (void)performDeleteMessage:(TGMessagePresentation *)m forEveryone:(BOOL)forEveryone;
- (void)performAddOfferWithSendDate:(int64_t)sendDate;
- (void)performApproveSuggestedPost;
- (void)performDeclineSuggestedPostWithComment:(NSString *)comment;
- (void)showForwardOptions;
- (void)showSuggestPostTimingSheet;
- (NSString *)transcriptFor:(TGMessagePresentation *)m;
- (void)performMessageAction:(NSString *)action;
- (void)confirmApproveSuggestedPost:(int64_t)messageId price:(NSString *)price senderName:(NSString *)senderName;
- (void)showDeclineSuggestedPostPrompt:(int64_t)messageId;
- (void)beginSuggestPostForMessageId:(int64_t)messageId currentPrice:(NSString *)priceText;
- (void)showFactCheckPromptForMessage:(int64_t)messageId existing:(NSString *)existing;
- (void)presentFactCheckFieldWithText:(NSString *)existing;
- (void)applyFactCheckText:(NSString *)text;
- (void)offerModerationForMessage:(TGMessagePresentation *)m;
- (void)showPinOptionsForMessage:(int64_t)messageId;
- (void)pickQuoteFromMessage:(TGMessagePresentation *)m;
- (BOOL)messageCanBeTranscribed:(TGMessagePresentation *)m;
- (void)transcribeMessage:(int64_t)messageId;
- (void)scheduleTranscriptFallbackCheckForMessage:(int64_t)messageId;
- (BOOL)transcriptionUpsellRequiredFor:(NSString *)errorMessage;
- (void)showTranscriptionFailureAlertFor:(NSString *)errorMessage;
- (void)translateMessage:(int64_t)messageId;
- (void)autoTranslateMessagesIfNeeded:(NSArray *)messages;
- (void)revertAutoTranslatedMessages;
- (void)summarizeMessage:(int64_t)messageId;

- (void)presentFactCheckFieldWithText:(NSString *)existing;
- (void)applyFactCheckText:(NSString *)text;

@end

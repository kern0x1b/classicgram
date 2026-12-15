#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@class TDError;
@class TDReportChatResult;
@class TDReportOption;

@interface TGProfileViewController (Reporting)

- (void)reportUser;

- (void)reportGroupWithOption:(NSData *)optionId text:(NSString *)text;

- (void)handleReportResult:(TDReportChatResult *)result error:(TDError *)error;

- (void)showReportOptionsSheet:(NSArray<TDReportOption *> *)options title:(NSString *)title;

- (void)promptForReportTextWithTitle:(NSString *)title optionId:(NSData *)optionId optional:(BOOL)optional;

@end

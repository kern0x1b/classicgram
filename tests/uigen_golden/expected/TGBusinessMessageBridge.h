#import <Foundation/Foundation.h>
#import "TGBusinessMessageContent.h"

@protocol TGBusinessMessageBridge <NSObject>

- (TGBusinessMessageContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)saveEnabled;
- (BOOL)enabled;
- (NSString *)enabledTitle;
- (NSString *)enabledFooter;
- (NSString *)messageHeader;
- (NSString *)shortcutDetail;
- (BOOL)hasPreview;
- (NSString *)shortcutPreview;
- (BOOL)recipientExistingChats;
- (BOOL)recipientNewChats;
- (BOOL)recipientContacts;
- (BOOL)recipientNonContacts;
- (NSString *)scheduleHeader;
- (BOOL)isGreeting;
- (BOOL)isAway;
- (BOOL)isCustomSchedule;
- (NSString *)inactivityText;
- (NSString *)scheduleText;
- (NSString *)startDateText;
- (NSString *)endDateText;
- (BOOL)offlineOnly;
- (void)openEndDatePicker;
- (void)openInactivityPicker;
- (void)openMessagePicker;
- (void)openSchedulePicker;
- (void)openStartDatePicker;
- (void)save;
- (void)setEnabled:(BOOL)value;
- (void)setOfflineOnly:(BOOL)value;
- (void)setRecipientContacts:(BOOL)value;
- (void)setRecipientExistingChats:(BOOL)value;
- (void)setRecipientNewChats:(BOOL)value;
- (void)setRecipientNonContacts:(BOOL)value;

@end

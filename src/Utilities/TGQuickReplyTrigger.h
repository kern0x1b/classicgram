#import <Foundation/Foundation.h>

NSRange TGQuickReplyTriggerRangeInText(NSString *text, NSUInteger caret);

@class TDQuickReplyShortcut;

NSArray<TDQuickReplyShortcut *> *TGQuickReplyMatches(NSArray<TDQuickReplyShortcut *> *shortcuts, NSString *query);

#ifndef TG_CHAT_ROWS_TESTS_H
#define TG_CHAT_ROWS_TESTS_H

#import <stddef.h>
#import <Foundation/Foundation.h>
#import "../support/tg_test.h"

extern const TGTestCaseEntry TGChatRowsCases[];
extern const size_t TGChatRowsCaseCount;
extern const TGTestCaseEntry TGChatRowsKnownCrashCases[];
extern const size_t TGChatRowsKnownCrashCaseCount;

NSString *TGChatRowsFixtureJSON(NSString *name);
TGTestOutcome TGChatRowsRunFixture(NSString *name);

#endif

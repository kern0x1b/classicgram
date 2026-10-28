#ifndef TG_HOST_TESTS_STORAGE_USAGE_TESTS_H
#define TG_HOST_TESTS_STORAGE_USAGE_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGStorageUsageTestNamesEveryFileTypeTheSchemaHas(void);
TGTestOutcome TGStorageUsageTestSizesAddUpAcrossChats(void);
TGTestOutcome TGStorageUsageTestLargestChatsAreSortedAndCapped(void);
TGTestOutcome TGStorageUsageTestChatUsageFindsOnlyThatChat(void);

#endif

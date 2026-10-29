#ifndef TG_HOST_TESTS_WEB_APP_BRIDGE_TESTS_H
#define TG_HOST_TESTS_WEB_APP_BRIDGE_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGWebAppBridgeTestWhichEventsAreRead(void);
TGTestOutcome TGWebAppBridgeTestWhatEachEventDoes(void);
TGTestOutcome TGWebAppBridgeTestWhichLinksOpen(void);
TGTestOutcome TGWebAppBridgeTestWhatThePageSeesOfTheHost(void);
TGTestOutcome TGWebAppBridgeTestWhereATelegramLinkGoes(void);
TGTestOutcome TGWebAppBridgeTestWhatTheMainAndBackButtonsCarry(void);
TGTestOutcome TGWebAppBridgeTestWhatRepliesThePageGets(void);

#endif

#ifndef TG_HOST_TESTS_FLATTEN_MESSAGE_FIXTURE_H
#define TG_HOST_TESTS_FLATTEN_MESSAGE_FIXTURE_H

#import "../../src/Wire/Flatten/TGFlattenMessage.h"

TGFlattenContext *TGFlattenMessageFixtureContext(void);
NSDictionary *TGFlattenMessageFixtureWithTypedMessage(NSDictionary *flat);

#endif

#ifndef TG_UPDATE_REPLAY_HARNESS_H
#define TG_UPDATE_REPLAY_HARNESS_H

#import <Foundation/Foundation.h>
#import "../support/tg_test.h"

@class TGClient;

typedef NS_ENUM(NSInteger, TGReplayInsertMode) {
	TGReplayInsertThroughHandler,
	TGReplayInsertChatsTyped
};

TGClient *TGReplayNewClient(void);
NSArray<NSString *> *TGReplayFixture(NSString *name);
void TGReplayApply(TGClient *client, NSArray<NSString *> *lines, TGReplayInsertMode mode,
	NSArray<NSNumber *> *chatIds, NSArray<NSNumber *> *userIds, TGTestOutcome *outcome);

#endif

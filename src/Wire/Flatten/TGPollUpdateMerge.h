#import <Foundation/Foundation.h>

@class TDMessage;
@class TDPoll;

TDMessage *TGMessagePollUpdated(TDMessage *message, TDPoll *poll);
NSArray *TGMessagesWithUpdatedPoll(NSArray *messages, TDPoll *poll, NSIndexSet **changedIndexes);

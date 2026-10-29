#ifndef TG_CHAT_ROWS_RUN_H
#define TG_CHAT_ROWS_RUN_H

#import <Foundation/Foundation.h>
#import "../support/tg_test.h"

@class TDMessage;

@interface TGChatRowsRun : NSObject

@property (nonatomic, copy) NSString *fixture;
@property (nonatomic, copy) NSString *source;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) BOOL group;
@property (nonatomic, assign) TGTestOutcome *outcome;

- (instancetype)initWithFixture:(NSString *)fixture outcome:(TGTestOutcome *)outcome;
- (void)guardStage:(NSString *)stage key:(NSString *)key work:(void (^)(void))work;
- (void)expect:(BOOL)condition stage:(NSString *)stage key:(NSString *)key reason:(NSString *)reason;
- (void)walkObject:(id)object path:(NSString *)path;

@end

void TGChatRowsCheckFlat(TGChatRowsRun *run, NSDictionary *flat);
void TGChatRowsCheckTypedAccessors(TGChatRowsRun *run, NSDictionary *flat, TDMessage *typed);
void TGChatRowsCheckMediaFacts(TGChatRowsRun *run, NSDictionary *flat, TDMessage *typed);
void TGChatRowsReadLayout(TGChatRowsRun *run, id layout);

#endif

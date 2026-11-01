#import <Foundation/Foundation.h>

NSArray<NSString *> *TGDemoEntityTypeNames(void);
NSArray<NSString *> *TGDemoScenarioLines(NSString *name);

@interface TGDemoIndex : NSObject
+ (instancetype)shared;
- (NSNumber *)accountID;
- (NSDictionary *)entityOfType:(NSString *)type key:(id)key;
- (NSDictionary *)entityOfType:(NSString *)type field:(NSString *)field value:(id)value;
- (NSDictionary *)messageWithID:(id)messageID inChat:(id)chatID;
- (NSDictionary *)privateChatWithUserID:(id)userID;
- (NSDictionary *)answerEntity:(NSDictionary *)entity what:(NSString *)what;
- (NSDictionary *)answerSingleton:(NSString *)type what:(NSString *)what;
- (NSDictionary *)answerTable:(NSString *)table key:(id)key what:(NSString *)what;
- (NSDictionary *)answerOwned:(NSString *)type key:(id)key member:(NSDictionary *)member what:(NSString *)what;
- (NSDictionary *)answerForList:(NSDictionary *)descriptor request:(NSDictionary *)request;
- (NSDictionary *)answerForDerivation:(NSString *)rule request:(NSDictionary *)request;
- (NSArray<NSDictionary *> *)updatesAfter:(NSString *)type request:(NSDictionary *)request;
- (NSArray<NSDictionary *> *)loadPageOf:(NSString *)type request:(NSDictionary *)request announced:(NSMutableDictionary<NSString *, NSNumber *> *)announced;
@end

#import <Foundation/Foundation.h>

NSArray<NSString *> *TGDemoScenarioLines(NSString *name);

@interface TGDemoStore : NSObject
@property (nonatomic) BOOL authorized;
@property (nonatomic, readonly) NSArray<NSDictionary *> *optionUpdates;
@property (nonatomic, readonly) NSDictionary *autosaveSettings;
@property (nonatomic, readonly) NSDictionary *storageStatistics;
@property (nonatomic, readonly) NSNumber *accountID;
- (NSDictionary *)userWithID:(NSNumber *)userID;
- (NSDictionary *)chatWithID:(NSNumber *)chatID;
- (NSDictionary *)optionNamed:(NSString *)name;
- (void)setOption:(NSDictionary *)value named:(NSString *)name;
- (NSDictionary *)scopeSettingsForScope:(NSDictionary *)scope;
- (NSArray<NSDictionary *> *)announceChatsInList:(NSDictionary *)list limit:(NSInteger)limit;
- (NSArray<NSNumber *> *)announcedChatIDsInList:(NSDictionary *)list limit:(NSInteger)limit;
- (NSArray<NSDictionary *> *)positionsOfChat:(NSNumber *)chatID;
- (NSArray<NSDictionary *> *)historyInChat:(NSNumber *)chatID fromMessageID:(long long)messageID offset:(long long)offset limit:(NSInteger)limit;
- (NSUInteger)messageCountInChat:(NSNumber *)chatID;
- (NSDictionary *)messageWithID:(NSNumber *)messageID inChat:(NSNumber *)chatID;
- (NSDictionary *)appendTextMessage:(NSString *)text toChat:(NSNumber *)chatID date:(NSInteger)date;
- (NSDictionary *)markChatReadInbox:(NSNumber *)chatID;
@end

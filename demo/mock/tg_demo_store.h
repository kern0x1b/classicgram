#import <Foundation/Foundation.h>

NSArray<NSString *> *TGDemoScenarioLines(NSString *name);

@interface TGDemoStore : NSObject
@property (nonatomic) BOOL authorized;
@property (nonatomic, readonly) NSArray<NSDictionary *> *optionUpdates;
@property (nonatomic, readonly) NSDictionary *autosaveSettings;
@property (nonatomic, readonly) NSDictionary *storageStatistics;
@property (nonatomic, readonly) NSArray<NSDictionary *> *sessions;
@property (nonatomic, readonly) NSNumber *accountID;
- (NSDictionary *)userWithID:(NSNumber *)userID;
- (NSDictionary *)userWithPhoneNumber:(NSString *)phoneNumber;
- (NSArray<NSNumber *> *)contactIDs;
- (NSDictionary *)fullInfoOfUser:(NSNumber *)userID;
- (NSDictionary *)chatWithID:(NSNumber *)chatID;
- (NSDictionary *)privateChatWithUserID:(NSNumber *)userID;
- (NSDictionary *)optionNamed:(NSString *)name;
- (void)setOption:(NSDictionary *)value named:(NSString *)name;
- (NSDictionary *)scopeSettingsForScope:(NSDictionary *)scope;
- (NSDictionary *)fileWithID:(NSNumber *)fileID;
- (NSArray<NSDictionary *> *)stickerSetsOfType:(NSString *)type;
- (NSDictionary *)accountObjectOfType:(NSString *)type;
- (void)setAccountObject:(NSDictionary *)object;
- (NSDictionary *)privacyRulesForSetting:(NSDictionary *)setting;
- (void)setPrivacyRules:(NSDictionary *)rules forSetting:(NSDictionary *)setting;
- (void)terminateSessionWithID:(NSString *)sessionID;
- (NSDictionary *)renameAccountFirstName:(NSString *)firstName lastName:(NSString *)lastName;
- (NSDictionary *)setAccountUsername:(NSString *)username;
- (NSDictionary *)setAccountBio:(NSString *)bio;
- (NSArray<NSDictionary *> *)announceChatsInList:(NSDictionary *)list limit:(NSInteger)limit;
- (NSArray<NSNumber *> *)announcedChatIDsInList:(NSDictionary *)list limit:(NSInteger)limit;
- (NSArray<NSDictionary *> *)positionsOfChat:(NSNumber *)chatID;
- (NSArray<NSDictionary *> *)historyInChat:(NSNumber *)chatID fromMessageID:(long long)messageID offset:(long long)offset limit:(NSInteger)limit;
- (NSUInteger)messageCountInChat:(NSNumber *)chatID;
- (NSDictionary *)messageWithID:(NSNumber *)messageID inChat:(NSNumber *)chatID;
- (NSDictionary *)appendTextMessage:(NSString *)text toChat:(NSNumber *)chatID date:(NSInteger)date;
- (NSDictionary *)markChatReadInbox:(NSNumber *)chatID;
@end

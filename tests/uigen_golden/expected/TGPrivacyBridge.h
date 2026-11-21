#import <Foundation/Foundation.h>
#import "TGPrivacyContent.h"

@protocol TGPrivacyItem <NSObject>

@property (nonatomic, readonly, assign) NSInteger current;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL enabled;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isCloseFriends;
@property (nonatomic, readonly, assign) BOOL isHiddenStories;
@property (nonatomic, readonly, assign) BOOL isNewChats;
@property (nonatomic, readonly, assign) BOOL isReadDate;
@property (nonatomic, readonly, assign) BOOL isRule;
@property (nonatomic, readonly, assign) BOOL isSensitive;
@property (nonatomic, readonly, assign) BOOL on;
@property (nonatomic, readonly, copy) NSString *setting;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGPrivacyBridge <NSObject>

- (TGPrivacyContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)passcodeText;
- (NSString *)twoStepText;
- (NSString *)loginEmailText;
- (NSInteger)autoDeleteSeconds;
- (NSInteger)accountTtlDays;
- (void)applyNewChatsFromEverybody:(NSInteger)value;
- (void)applyReadDateShown:(BOOL)value;
- (void)chooseAccountTtl:(NSInteger)value;
- (void)chooseAutoDelete:(NSInteger)value;
- (void)confirmAccountDeletion;
- (void)openBlockedUsers;
- (void)openConnectedWebsites;
- (void)openPasscode;
- (void)openTwoStep;
- (void)setSensitiveContent:(BOOL)value;
- (void)startLoginEmail;
- (void)selectItem:(id<TGPrivacyItem>)item;

@end

#import <Foundation/Foundation.h>
#import "TGPrivacyBridge.h"

@class TGPrivacyRowModel;

@protocol TGPrivacyListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGPrivacyRowModel *)model;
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

@end

@interface TGPrivacyListItem : NSObject <TGPrivacyItem>

@property (nonatomic, assign) NSInteger current;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isCloseFriends;
@property (nonatomic, assign) BOOL isHiddenStories;
@property (nonatomic, assign) BOOL isNewChats;
@property (nonatomic, assign) BOOL isReadDate;
@property (nonatomic, assign) BOOL isRule;
@property (nonatomic, assign) BOOL isSensitive;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) NSString *setting;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGPrivacyRowModel *model;

@end

@interface TGPrivacyListBridge : NSObject <TGPrivacyBridge>

@property (nonatomic, weak) id<TGPrivacyListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

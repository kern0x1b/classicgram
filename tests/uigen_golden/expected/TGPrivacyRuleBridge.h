#import <Foundation/Foundation.h>
#import "TGPrivacyRuleContent.h"

@protocol TGPrivacyRuleItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isCheck;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGPrivacyRuleBridge <NSObject>

- (TGPrivacyRuleContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)valueFooter;
- (BOOL)showsExceptions;
- (void)selectItem:(id<TGPrivacyRuleItem>)item;
- (void)toggleItem:(id<TGPrivacyRuleItem>)item on:(BOOL)on;

@end

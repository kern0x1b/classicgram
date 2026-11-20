#import <Foundation/Foundation.h>
#import "TGPrivacyRuleBridge.h"

@class TGPrivacyRuleRowModel;

@protocol TGPrivacyRuleListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectExceptionsModel:(TGPrivacyRuleRowModel *)model;
- (BOOL)isSelectedExceptionsModel:(TGPrivacyRuleRowModel *)model;
- (void)setExceptionsModel:(TGPrivacyRuleRowModel *)model on:(BOOL)on;
- (void)selectValuesModel:(TGPrivacyRuleRowModel *)model;
- (BOOL)isSelectedValuesModel:(TGPrivacyRuleRowModel *)model;
- (NSString *)screenTitle;
- (NSString *)valueFooter;
- (BOOL)showsExceptions;

@end

@interface TGPrivacyRuleListItem : NSObject <TGPrivacyRuleItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isCheck;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGPrivacyRuleListBridge : NSObject <TGPrivacyRuleBridge>

@property (nonatomic, weak) id<TGPrivacyRuleListHandler> handler;
@property (nonatomic, copy) NSArray *exceptionsModels;
@property (nonatomic, copy) NSArray *valuesModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

#import <Foundation/Foundation.h>
#import "TGPrivacyContactPickerBridge.h"

@class TDUser;

@protocol TGPrivacyContactPickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDUser *)model;
- (BOOL)isSelectedModel:(TDUser *)model;
- (NSString *)screenTitle;

@end

@interface TGPrivacyContactPickerListItem : NSObject <TGPrivacyContactPickerItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) TDUser *model;

@end

@interface TGPrivacyContactPickerListBridge : NSObject <TGPrivacyContactPickerBridge>

@property (nonatomic, weak) id<TGPrivacyContactPickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

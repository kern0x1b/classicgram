#import <Foundation/Foundation.h>
#import "TGPrivacyContactPickerContent.h"

@protocol TGPrivacyContactPickerItem <NSObject>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGPrivacyContactPickerBridge <NSObject>

- (TGPrivacyContactPickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (void)selectItem:(id<TGPrivacyContactPickerItem>)item;

@end

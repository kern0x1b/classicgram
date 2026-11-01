#import <Foundation/Foundation.h>
#import "TGNotificationToneContent.h"

@protocol TGNotificationToneItem <NSObject>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *toneId;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGNotificationToneBridge <NSObject>

- (TGNotificationToneContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGNotificationToneItem>)item;

@end

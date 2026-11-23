#import <Foundation/Foundation.h>
#import "TGNotificationSoundsContent.h"

@protocol TGNotificationSoundsItem <NSObject>

@property (nonatomic, readonly, assign) long long soundId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *trailing;

@end

@protocol TGNotificationSoundsBridge <NSObject>

- (TGNotificationSoundsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)soundsFooter;
- (BOOL)isLoading;
- (BOOL)loadFailedNotice;
- (void)selectItem:(id<TGNotificationSoundsItem>)item;
- (void)longPressItem:(id<TGNotificationSoundsItem>)item;

@end

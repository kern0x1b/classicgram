#import <Foundation/Foundation.h>
#import "TGNotificationSoundsBridge.h"

@class TDNotificationSound;

@protocol TGNotificationSoundsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDNotificationSound *)model;
- (void)longPressModel:(TDNotificationSound *)model;
- (NSString *)soundsFooter;
- (BOOL)isLoading;
- (BOOL)loadFailedNotice;

@end

@interface TGNotificationSoundsListItem : NSObject <TGNotificationSoundsItem>

@property (nonatomic, assign) long long soundId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *trailing;
@property (nonatomic, strong) TDNotificationSound *model;

@end

@interface TGNotificationSoundsListBridge : NSObject <TGNotificationSoundsBridge>

@property (nonatomic, weak) id<TGNotificationSoundsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

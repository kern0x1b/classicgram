#import <Foundation/Foundation.h>
#import "TGNotificationsBridge.h"

@class NSDictionary;

@protocol TGNotificationsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)setBadgeRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectChannelRowsModel:(NSDictionary *)model;
- (void)setChannelRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)setContactRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectGroupRowsModel:(NSDictionary *)model;
- (void)setGroupRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)setInAppRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectPrivateRowsModel:(NSDictionary *)model;
- (void)setPrivateRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)setReactionRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectSoundRowsModel:(NSDictionary *)model;
- (void)selectStoriesRowsModel:(NSDictionary *)model;
- (void)resetAllNotificationsWithCompletion:(void (^)(BOOL success))completion;
- (void)setPollVoteSource:(NSInteger)value;
- (void)setReactionSource:(NSInteger)value;

@end

@interface TGNotificationsListItem : NSObject <TGNotificationsItem>

@property (nonatomic, assign) NSInteger choiceCurrent;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isPoll;
@property (nonatomic, assign) BOOL isSource;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGNotificationsListBridge : NSObject <TGNotificationsBridge>

@property (nonatomic, weak) id<TGNotificationsListHandler> handler;
@property (nonatomic, copy) NSArray *badgeRowsModels;
@property (nonatomic, copy) NSArray *channelRowsModels;
@property (nonatomic, copy) NSArray *contactRowsModels;
@property (nonatomic, copy) NSArray *groupRowsModels;
@property (nonatomic, copy) NSArray *inAppRowsModels;
@property (nonatomic, copy) NSArray *privateRowsModels;
@property (nonatomic, copy) NSArray *reactionRowsModels;
@property (nonatomic, copy) NSArray *soundRowsModels;
@property (nonatomic, copy) NSArray *storiesRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

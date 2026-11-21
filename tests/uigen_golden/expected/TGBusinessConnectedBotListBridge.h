#import <Foundation/Foundation.h>
#import "TGBusinessConnectedBotBridge.h"

@class TGBusinessBotToggleModel;

@protocol TGBusinessConnectedBotListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (BOOL)isSelectedRecipientsModel:(TGBusinessBotToggleModel *)model;
- (void)setRecipientsModel:(TGBusinessBotToggleModel *)model on:(BOOL)on;
- (BOOL)isSelectedRightsModel:(TGBusinessBotToggleModel *)model;
- (void)setRightsModel:(TGBusinessBotToggleModel *)model on:(BOOL)on;
- (NSString *)botDetail;
- (BOOL)canSave;
- (BOOL)hasBot;
- (void)askForBotUsername;
- (void)confirmDisconnect;
- (void)save;

@end

@interface TGBusinessConnectedBotListItem : NSObject <TGBusinessConnectedBotItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGBusinessConnectedBotListBridge : NSObject <TGBusinessConnectedBotBridge>

@property (nonatomic, weak) id<TGBusinessConnectedBotListHandler> handler;
@property (nonatomic, copy) NSArray *recipientsModels;
@property (nonatomic, copy) NSArray *rightsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

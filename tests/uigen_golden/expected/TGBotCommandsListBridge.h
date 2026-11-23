#import <Foundation/Foundation.h>
#import "TGBotCommandsBridge.h"

@class NSDictionary;

@protocol TGBotCommandsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;

@end

@interface TGBotCommandsListItem : NSObject <TGBotCommandsItem>

@property (nonatomic, copy) NSString *command;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGBotCommandsListBridge : NSObject <TGBotCommandsBridge>

@property (nonatomic, weak) id<TGBotCommandsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

#import <Foundation/Foundation.h>
#import "TGBotCommandsContent.h"

@protocol TGBotCommandsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *command;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGBotCommandsBridge <NSObject>

- (TGBotCommandsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGBotCommandsItem>)item;

@end

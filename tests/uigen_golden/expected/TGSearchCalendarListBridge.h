#import <Foundation/Foundation.h>
#import "TGSearchCalendarBridge.h"

@class NSDictionary;

@protocol TGSearchCalendarListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;

@end

@interface TGSearchCalendarListItem : NSObject <TGSearchCalendarItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGSearchCalendarListBridge : NSObject <TGSearchCalendarBridge>

@property (nonatomic, weak) id<TGSearchCalendarListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

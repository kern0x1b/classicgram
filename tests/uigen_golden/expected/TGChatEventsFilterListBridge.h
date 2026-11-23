#import <Foundation/Foundation.h>
#import "TGChatEventsFilterBridge.h"

@class NSDictionary;

@protocol TGChatEventsFilterListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectAdminsModel:(NSDictionary *)model;
- (BOOL)isSelectedAdminsModel:(NSDictionary *)model;
- (void)setAdminsModel:(NSDictionary *)model on:(BOOL)on;
- (BOOL)isSelectedAllModel:(NSDictionary *)model;
- (void)setAllModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectCategoriesModel:(NSDictionary *)model;
- (BOOL)isSelectedCategoriesModel:(NSDictionary *)model;
- (BOOL)canDone;
- (BOOL)hasAdmins;
- (void)cancelPressed;
- (void)donePressed;

@end

@interface TGChatEventsFilterListItem : NSObject <TGChatEventsFilterItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isCheck;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, assign) NSInteger rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGChatEventsFilterListBridge : NSObject <TGChatEventsFilterBridge>

@property (nonatomic, weak) id<TGChatEventsFilterListHandler> handler;
@property (nonatomic, copy) NSArray *adminsModels;
@property (nonatomic, copy) NSArray *allModels;
@property (nonatomic, copy) NSArray *categoriesModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

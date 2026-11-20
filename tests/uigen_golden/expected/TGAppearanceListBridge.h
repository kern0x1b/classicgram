#import <Foundation/Foundation.h>
#import "TGAppearanceBridge.h"

@class NSDictionary;

@protocol TGAppearanceListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectBackgroundRowsModel:(NSDictionary *)model;
- (void)setBackgroundRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectChatRowsModel:(NSDictionary *)model;
- (void)setChatRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectMessageRowsModel:(NSDictionary *)model;
- (void)setMessageRowsModel:(NSDictionary *)model on:(BOOL)on;

@end

@interface TGAppearanceListItem : NSObject <TGAppearanceItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGAppearanceListBridge : NSObject <TGAppearanceBridge>

@property (nonatomic, weak) id<TGAppearanceListHandler> handler;
@property (nonatomic, copy) NSArray *backgroundRowsModels;
@property (nonatomic, copy) NSArray *chatRowsModels;
@property (nonatomic, copy) NSArray *messageRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

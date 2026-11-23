#import <Foundation/Foundation.h>
#import "TGColourBridge.h"

@class NSDictionary;

@protocol TGColourListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectAccentRowsModel:(NSDictionary *)model;
- (BOOL)isSelectedAccentRowsModel:(NSDictionary *)model;
- (void)selectProfileRowsModel:(NSDictionary *)model;
- (BOOL)isSelectedProfileRowsModel:(NSDictionary *)model;
- (NSString *)profileFooter;
- (NSString *)screenTitle;

@end

@interface TGColourListItem : NSObject <TGColourItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) NSInteger rgb;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGColourListBridge : NSObject <TGColourBridge>

@property (nonatomic, weak) id<TGColourListHandler> handler;
@property (nonatomic, copy) NSArray *accentRowsModels;
@property (nonatomic, copy) NSArray *profileRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

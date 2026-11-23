#import <Foundation/Foundation.h>
#import "TGMessageInfoBridge.h"

@class TGMessageInfoRowModel;

@protocol TGMessageInfoListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGMessageInfoRowModel *)model;
- (void)changeModel:(TGMessageInfoRowModel *)model value:(NSInteger)value;

@end

@interface TGMessageInfoListItem : NSObject <TGMessageInfoItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isAction;
@property (nonatomic, assign) BOOL isDestructive;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isRating;
@property (nonatomic, assign) BOOL isValue;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGMessageInfoRowModel *model;

@end

@interface TGMessageInfoListBridge : NSObject <TGMessageInfoBridge>

@property (nonatomic, weak) id<TGMessageInfoListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

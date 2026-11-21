#import <Foundation/Foundation.h>
#import "TGFileDetailsBridge.h"

@class NSDictionary;

@protocol TGFileDetailsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectActionRowsModel:(NSDictionary *)model;
- (BOOL)isBusy;
- (NSString *)fileTitle;

@end

@interface TGFileDetailsListItem : NSObject <TGFileDetailsItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isLink;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGFileDetailsListBridge : NSObject <TGFileDetailsBridge>

@property (nonatomic, weak) id<TGFileDetailsListHandler> handler;
@property (nonatomic, copy) NSArray *actionRowsModels;
@property (nonatomic, copy) NSArray *infoRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

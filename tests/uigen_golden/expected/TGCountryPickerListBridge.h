#import <Foundation/Foundation.h>
#import "TGCountryPickerBridge.h"

@class TGCountryRowModel;

@protocol TGCountryPickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGCountryRowModel *)model;
- (NSArray *)indexTitles;
- (void)applyQuery:(NSString *)value;
- (void)cancelPressed;

@end

@interface TGCountryPickerListItem : NSObject <TGCountryPickerItem>

@property (nonatomic, copy) NSString *code;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL reservesIndex;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGCountryRowModel *model;

@end

@interface TGCountryPickerListBridge : NSObject <TGCountryPickerBridge>

@property (nonatomic, weak) id<TGCountryPickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

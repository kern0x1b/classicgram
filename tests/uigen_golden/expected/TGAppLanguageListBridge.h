#import <Foundation/Foundation.h>
#import "TGAppLanguageBridge.h"

@class TGLanguagePackRowModel;

@protocol TGAppLanguageListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGLanguagePackRowModel *)model;
- (void)removeModel:(TGLanguagePackRowModel *)model;
- (BOOL)showsTranslateButton;
- (void)setShowsTranslateButton:(BOOL)value;

@end

@interface TGAppLanguageListItem : NSObject <TGAppLanguageItem>

@property (nonatomic, assign) BOOL checked;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL removable;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGLanguagePackRowModel *model;

@end

@interface TGAppLanguageListBridge : NSObject <TGAppLanguageBridge>

@property (nonatomic, weak) id<TGAppLanguageListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

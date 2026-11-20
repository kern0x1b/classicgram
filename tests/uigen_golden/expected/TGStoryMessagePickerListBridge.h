#import <Foundation/Foundation.h>
#import "TGStoryMessagePickerBridge.h"

@class TGMessagePresentation;

@protocol TGStoryMessagePickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGMessagePresentation *)model;
- (NSString *)chatTitle;
- (void)cancelPicker;

@end

@interface TGStoryMessagePickerListItem : NSObject <TGStoryMessagePickerItem>

@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGMessagePresentation *model;

@end

@interface TGStoryMessagePickerListBridge : NSObject <TGStoryMessagePickerBridge>

@property (nonatomic, weak) id<TGStoryMessagePickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

#import <Foundation/Foundation.h>
#import "TGStoryContactPickerBridge.h"

@class TDUser;

@protocol TGStoryContactPickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDUser *)model;
- (BOOL)isSelectedModel:(TDUser *)model;
- (NSString *)pickerTitle;
- (void)cancelPicker;
- (void)donePicker;

@end

@interface TGStoryContactPickerListItem : NSObject <TGStoryContactPickerItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) long long contactId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TDUser *model;

@end

@interface TGStoryContactPickerListBridge : NSObject <TGStoryContactPickerBridge>

@property (nonatomic, weak) id<TGStoryContactPickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

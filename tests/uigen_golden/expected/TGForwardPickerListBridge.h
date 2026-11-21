#import <Foundation/Foundation.h>
#import "TGForwardPickerBridge.h"

@class TGForwardPickerRow;

@protocol TGForwardPickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGForwardPickerRow *)model;
- (NSString *)screenTitle;
- (NSString *)doneTitle;
- (BOOL)canFinish;
- (BOOL)allowsMultiplePicks;
- (NSArray *)modeTitles;
- (NSInteger)modeIndex;
- (NSArray *)sectionIndexTitles;
- (void)cancelPressed;
- (void)donePressed;
- (void)searchChanged:(NSString *)value;
- (void)selectMode:(NSInteger)value;

@end

@interface TGForwardPickerListItem : NSObject <TGForwardPickerItem>

@property (nonatomic, assign) NSInteger height;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isChat;
@property (nonatomic, assign) BOOL isEmpty;
@property (nonatomic, strong) id rowData;
@property (nonatomic, assign) BOOL sectionFirst;
@property (nonatomic, copy) NSString *sectionKey;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, strong) TGForwardPickerRow *model;

@end

@interface TGForwardPickerListBridge : NSObject <TGForwardPickerBridge>

@property (nonatomic, weak) id<TGForwardPickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

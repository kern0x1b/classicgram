#import <Foundation/Foundation.h>
#import "TGPollComposerBridge.h"

@class TGPollOptionRow;

@protocol TGPollComposerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)changeModel:(TGPollOptionRow *)model text:(NSString *)text;
- (void)markModel:(TGPollOptionRow *)model;
- (void)removeModel:(TGPollOptionRow *)model;
- (NSString *)questionText;
- (NSString *)explanationText;
- (BOOL)anonymous;
- (BOOL)multipleAnswers;
- (BOOL)quizMode;
- (BOOL)allowsMultiple;
- (BOOL)canSend;
- (NSString *)optionsFooter;
- (NSString *)settingsFooter;
- (void)cancelPressed;
- (void)sendPressed;
- (void)setAnonymous:(BOOL)value;
- (void)setExplanationText:(NSString *)value;
- (void)setMultipleAnswers:(BOOL)value;
- (void)setQuestionText:(NSString *)value;
- (void)setQuizMode:(BOOL)value;

@end

@interface TGPollComposerListItem : NSObject <TGPollComposerItem>

@property (nonatomic, assign) BOOL canRemove;
@property (nonatomic, assign) BOOL checked;
@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic, assign) BOOL plain;
@property (nonatomic, assign) NSInteger position;
@property (nonatomic, assign) BOOL showsCheck;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, strong) TGPollOptionRow *model;

@end

@interface TGPollComposerListBridge : NSObject <TGPollComposerBridge>

@property (nonatomic, weak) id<TGPollComposerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

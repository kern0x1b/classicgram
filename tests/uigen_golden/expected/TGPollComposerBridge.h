#import <Foundation/Foundation.h>
#import "TGPollComposerContent.h"

@protocol TGPollComposerItem <NSObject>

@property (nonatomic, readonly, assign) BOOL canRemove;
@property (nonatomic, readonly, assign) BOOL checked;
@property (nonatomic, readonly, copy) NSString *placeholder;
@property (nonatomic, readonly, assign) BOOL plain;
@property (nonatomic, readonly, assign) NSInteger position;
@property (nonatomic, readonly, assign) BOOL showsCheck;
@property (nonatomic, readonly, copy) NSString *text;

@end

@protocol TGPollComposerBridge <NSObject>

- (TGPollComposerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)changeItem:(id<TGPollComposerItem>)item text:(NSString *)text;
- (void)markItem:(id<TGPollComposerItem>)item;
- (void)removeItem:(id<TGPollComposerItem>)item;

@end

#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (MessageFacts)
- (BOOL)messageBurnsOnOpening:(TGMessagePresentation *)m;
- (BOOL)quoteIsVideoNoteFor:(TGMessagePresentation *)m;
- (NSString *)quoteAuthorFor:(TGMessagePresentation *)m;
- (NSString *)quoteDisplayTextFor:(TGMessagePresentation *)m;
- (NSArray *)quoteEntitiesFor:(TGMessagePresentation *)m;
- (NSString *)quoteTextFor:(TGMessagePresentation *)m;
- (UIImage *)quoteThumbnailFor:(TGMessagePresentation *)m;
- (NSString *)viewCountTextFor:(TGMessagePresentation *)m;

@end

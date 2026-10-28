#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

int64_t TGStorySenderId(NSDictionary *_Nullable sender);

NSDictionary *_Nullable TGStoryAreaFlattened(NSDictionary *_Nullable raw);
NSDictionary *_Nullable TGStoryFlattened(NSDictionary *_Nullable raw);
NSArray *TGStoriesFlattened(NSArray *_Nullable list);
NSDictionary *_Nullable TGStoryAlbumFlattened(NSDictionary *_Nullable raw);

NSString *TGStoryErrorText(NSString *_Nullable message);
NSString *TGStoryLimitReason(NSString *_Nullable type);

NSString *TGStoryPrivacyName(NSDictionary *_Nullable settings);

NSString *TGStoryReactionEmoji(NSDictionary *_Nullable type);
NSNumber *_Nullable TGStoryLargestPhotoId(NSDictionary *_Nullable photo);

NS_ASSUME_NONNULL_END

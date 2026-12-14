#import <Foundation/Foundation.h>

@class TDRecommendedChatFolder;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGFolderListRowKind) {
	TGFolderListRowKindAll,
	TGFolderListRowKindFolder,
	TGFolderListRowKindNew,
	TGFolderListRowKindTags,
	TGFolderListRowKindRecommended,
};

@interface TGFolderListRow : NSObject

@property (nonatomic, assign, readonly) TGFolderListRowKind kind;
@property (nonatomic, assign, readonly) NSInteger folderId;
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, copy, readonly) NSString *icon;
@property (nonatomic, strong, nullable) NSNumber *count;
@property (nonatomic, assign, readonly) BOOL value;
@property (nonatomic, strong, readonly, nullable) TDRecommendedChatFolder *recommendation;

@property (nonatomic, copy, readonly) NSString *key;
@property (nonatomic, assign, readonly) BOOL isAll;
@property (nonatomic, assign, readonly) BOOL isFolder;
@property (nonatomic, assign, readonly) BOOL isNewFolder;
@property (nonatomic, assign, readonly) BOOL isTags;

+ (instancetype)allRow;
+ (instancetype)newFolderRow;
+ (instancetype)tagsRowWithValue:(BOOL)value;
+ (instancetype)folderRowWithIdentifier:(NSInteger)folderId name:(NSString *)name icon:(nullable NSString *)icon;
+ (instancetype)recommendedRowForEntry:(TDRecommendedChatFolder *)entry name:(NSString *)name icon:(NSString *)icon;

@end

NS_ASSUME_NONNULL_END

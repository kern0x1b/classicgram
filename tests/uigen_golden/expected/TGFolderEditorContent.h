#import <Foundation/Foundation.h>

@interface TGFolderEditorContent : NSObject

@property (nonatomic, copy) NSArray *deleteRows;
@property (nonatomic, copy) NSArray *detailRows;
@property (nonatomic, copy) NSArray *excludeRows;
@property (nonatomic, copy) NSArray *includeRows;
@property (nonatomic, copy) NSArray *inviteRows;

@end

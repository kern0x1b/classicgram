#import <Foundation/Foundation.h>

NSString *TGFolderEditorIdentifier(id model);
NSString *TGFolderEditorTitle(id model);
NSString *TGFolderEditorDetail(id model);
BOOL TGFolderEditorValue(id model);
BOOL TGFolderEditorRemovable(id model);
BOOL TGFolderEditorEnabled(id model);
int64_t TGFolderEditorColourId(id model);
NSArray *TGFolderEditorColours(id model);
int64_t TGFolderEditorChatId(id model);
BOOL TGFolderEditorIsName(id model);
BOOL TGFolderEditorIsIcon(id model);
BOOL TGFolderEditorIsColour(id model);
BOOL TGFolderEditorIsSwitch(id model);

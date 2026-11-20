#import "TGLanguagePackRowModel.h"
#import "TDLib.h"
#import "TGStrings.h"

@implementation TGLanguagePackRowModel

+ (instancetype)modelWithPack:(TDLanguagePackInfo *)pack current:(NSString *)current suggested:(NSString *)suggested {
	NSString *packId = pack.identifier;
	NSString *nativeName = pack.nativeName;
	NSString *englishName = pack.name;
	if (!nativeName.length)
		NSLog(@"language pack %@ has no native name", packId);
	NSString *languageName = nativeName;
	NSMutableArray *parts = [NSMutableArray array];
	if (englishName.length && ![englishName isEqualToString:languageName])
		[parts addObject:englishName];
	if (pack.isInstalled)
		[parts addObject:TGStr_Localization_Downloaded()];
	if (suggested.length && [suggested isEqualToString:packId])
		[parts addObject:TGStr_Localization_SuggestedHere()];
	TGLanguagePackRowModel *model = [[TGLanguagePackRowModel alloc] init];
	model->_identifier = [NSString stringWithFormat:@"language.%@", packId];
	model->_title = languageName.length ? languageName : TGStr_Settings_AppLanguage();
	model->_subtitle = [parts componentsJoinedByString:@" - "];
	model->_checked = [packId isEqualToString:current];
	model->_removable = pack.isInstalled && ![packId isEqualToString:@"en"] && ![packId isEqualToString:current];
	model->_language = pack;
	return model;
}

@end

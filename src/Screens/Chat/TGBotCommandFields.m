#import "TGBotCommandFields.h"

NSString *TGBotCommandName(id command) {
	return [command isKindOfClass:[NSString class]] ? command : @"";
}

NSString *TGBotCommandTitle(id command) {
	return [NSString stringWithFormat:@"/%@", TGBotCommandName(command)];
}

NSString *TGBotCommandDescription(id description) {
	return [description isKindOfClass:[NSString class]] && [description length] ? description : nil;
}

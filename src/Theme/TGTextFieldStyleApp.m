#import "TGTextFieldStyle.h"
#import "TGTheme.h"

void TGStyleTextField(UITextField *field) {
	TGStyleTextFieldWithTextColour(field, [[TGTheme shared] primaryTextColour]);
}

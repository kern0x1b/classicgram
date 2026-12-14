#import "TGPremiumGiftCode.h"
#import "TDLib.h"
#import "TDError.h"
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGPremiumService.h"
#import "TGPremiumViewControllerInternal.h"
#import "TGStrings.h"

void TGPremiumPresentGiftCode(NSString *code, void (^applied)(void)) {
	[TGPremiumService checkGiftCodeWithCode:code completion:^(TDPremiumGiftCodeInfo *info, TDError *error) {
		if (error != nil) {
			TGAlertView *fail = [TGAlertView alloc];
			fail = [fail initWithTitle:TGStr_Error_Premium_Code()
							   message:TGFriendlyErrorText(error.message, TGStr_Login_InvalidCodeError())
					 cancelButtonTitle:TGStr_Common_OK()
						 okButtonTitle:nil
					   completionBlock:nil];
			[fail show];
			return;
		}
		NSMutableString *message = [NSMutableString stringWithString:code];
		NSInteger months = info.monthCount;
		NSInteger days = info.dayCount;
		if (months > 0)
			[message appendFormat:@"\n%@", TGStr_Premium_MonthsOfPremium(months)];
		else if (days > 0)
			[message appendFormat:@"\n%@", TGStr_Premium_DaysOfPremium(days)];
		if (info.isFromGiveaway)
			[message appendFormat:@"\n%@", TGStr_Premium_FromAGiveaway()];
		NSString *created = TGPremiumDateText(@(info.creationDate));
		if (created.length)
			[message appendFormat:@"\n%@", TGStr_Premium_CreatedDate(created)];
		if (info.useDate > 0) {
			NSString *usedDate = TGPremiumDateText(@(info.useDate));
			[message appendFormat:@"\n%@", usedDate.length
				? TGStr_GiftLink_UsedFooter(usedDate)
				: TGStr_Premium_AlreadyUsed()];
			TGAlertView *alert = [TGAlertView alloc];
			alert = [alert initWithTitle:TGStr_GiftLink_Title()
								 message:message
					   cancelButtonTitle:TGStr_Common_OK()
						   okButtonTitle:nil
						 completionBlock:nil];
			[alert show];
			return;
		}
		[message appendFormat:@"\n%@", TGStr_GiftLink_NotUsedFooter()];
		void (^redeem)(bool) = ^(bool okPressed) {
			if (!okPressed)
				return;
			[TGPremiumService applyGiftCodeWithCode:code completion:^(__unused TDOk *ok, TDError *applyError) {
				NSString *resultText = applyError == nil
					? TGStr_Premium_TheCodeWasAppliedToThis()
					: TGFriendlyErrorText(applyError.message, TGStr_Premium_TheCodeCouldNotBeRedeemed());
				TGAlertView *result = [TGAlertView alloc];
				result = [result initWithTitle:TGStr_GiftLink_Title()
									   message:resultText
							 cancelButtonTitle:TGStr_Common_OK()
								 okButtonTitle:nil
							   completionBlock:nil];
				[result show];
				if (applyError == nil)
					applied();
			}];
		};
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:TGStr_GiftLink_Title()
							 message:message
				   cancelButtonTitle:TGStr_Common_Close()
					   okButtonTitle:TGStr_GiftLink_UseLink()
					 completionBlock:redeem];
		[alert show];
	}];
}

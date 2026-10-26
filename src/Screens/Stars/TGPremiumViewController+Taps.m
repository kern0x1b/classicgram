#import "TGPremiumViewController.h"
#import "TGFriendlyError.h"
#import "TGPremiumViewControllerInternal.h"
#import "TGPremiumListViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Premium.h"
#import "TGAlertView.h"

@implementation TGPremiumViewController (Taps)

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if ([self isCommentRow:indexPath])
		return;

	if (indexPath.section == TGPremiumSectionLimits && self.limits.count) {
		id rawLimit = self.limits[indexPath.row];
		if (![rawLimit isKindOfClass:[NSDictionary class]])
			return;
		[self showLimitDetail:rawLimit];
		return;
	}

	if (indexPath.section == TGPremiumSectionBoosts && self.slotsLoaded) {
		switch (indexPath.row) {
			case 0:
			case 1:
				[self pushListWithMode:TGPremiumListBoostLevels title:TGStr_Premium_BoostLevels()];
				break;
			default:
				[self pushListWithMode:TGPremiumListGiveaways title:TGStr_Premium_Giveaways()];
				break;
		}
		return;
	}

	if (indexPath.section == TGPremiumSectionFeatures && self.features.count) {
		if (indexPath.row == (NSInteger)self.features.count) {
			[self pushListWithMode:TGPremiumListBusiness title:TGStr_Premium_Business()];
			return;
		}
		id rawFeature = self.features[indexPath.row];
		if (![rawFeature isKindOfClass:[NSDictionary class]])
			return;
		NSDictionary *feature = rawFeature;
		if (![self featureIsSupported:feature])
			return;
		NSString *type = feature[@"type"];
		if ([type isKindOfClass:[NSString class]] && type.length)
			[[TGClient shared] viewPremiumFeature:type];
		NSString *subtitle = feature[@"subtitle"];
		if (![subtitle isKindOfClass:[NSString class]] || !subtitle.length)
			return;
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:feature[@"title"]
							 message:subtitle
					   cancelButtonTitle:TGStr_Common_OK()
						   okButtonTitle:nil
						 completionBlock:nil];
		[alert show];
		return;
	}

	if (indexPath.section != TGPremiumSectionGiftCode)
		return;

	[self pushListWithMode:TGPremiumListGiftCodes title:TGStr_Premium_GiftCodes()];
}

- (void)pushListWithMode:(NSInteger)mode title:(NSString *)title {
	TGPremiumListViewController *list = [[TGPremiumListViewController alloc]
		initWithMode:mode
			  chatId:0
			   title:title];
	[self.navigationController pushViewController:list animated:YES];
}

- (void)showLimitDetail:(NSDictionary *)limit {
	NSString *type = [limit[@"type"] isKindOfClass:[NSString class]] ? limit[@"type"] : @"";
	NSString *title = [limit[@"title"] isKindOfClass:[NSString class]] && [limit[@"title"] length] ? limit[@"title"] : type;
	if (!type.length)
		return;
	BOOL premium = [[TGClient shared] isPremiumAccount];
	[[TGClient shared] premiumLimit:type completion:^(NSDictionary *fresh) {
		NSDictionary *shown = [fresh isKindOfClass:[NSDictionary class]] ? fresh : limit;
		NSString *message = TGStr_Premium_WithoutPremiumWithPremiumThisAccount((int)[shown[@"default"] integerValue], (int)[shown[@"premium"] integerValue], (int)[shown[premium ? @"premium" : @"default"] integerValue]);
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:title
							 message:message
					   cancelButtonTitle:TGStr_Common_OK()
						   okButtonTitle:nil
						 completionBlock:nil];
		[alert show];
	}];
}

- (void)checkCode:(NSString *)code {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] checkGiftCode:code completion:^(NSDictionary *info) {
		if (![info isKindOfClass:[NSDictionary class]]) {
			TGAlertView *alert = [TGAlertView alloc];
			alert = [alert initWithTitle:TGStr_GiftLink_Title()
								  message:TGStr_Login_InvalidCodeError()
						cancelButtonTitle:TGStr_Common_OK()
							okButtonTitle:nil
						  completionBlock:nil];
			[alert show];
			return;
		}
		NSMutableString *message = [NSMutableString string];
		NSInteger months = [info[@"months"] integerValue];
		NSInteger days = [info[@"days"] integerValue];
		if (months > 0)
			[message appendFormat:@"%@\n", TGStr_Premium_MonthsOfPremium(months)];
		else if (days > 0)
			[message appendFormat:@"%@\n", TGStr_Premium_DaysOfPremium(days)];
		if ([info[@"fromGiveaway"] boolValue])
			[message appendFormat:@"%@\n", TGStr_Premium_FromAGiveaway()];
		NSString *created = TGPremiumDateText(info[@"creationDate"]);
		if (created.length)
			[message appendFormat:@"%@\n", TGStr_Premium_CreatedDate(created)];

		if ([info[@"used"] boolValue]) {
			NSString *usedDate = TGPremiumDateText(info[@"useDate"]);
			[message appendString:usedDate.length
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

		[message appendString:TGStr_GiftLink_NotUsedFooter()];
		void (^applied)(BOOL, NSString *) = ^(BOOL ok, NSString *error) {
			NSString *failure = TGFriendlyErrorText(error, TGStr_Premium_TheCodeCouldNotBeRedeemed());
			NSString *resultTitle = TGStr_GiftLink_Title();
			NSString *resultText = ok ? TGStr_Premium_TheCodeWasAppliedToThis() : failure;
			TGAlertView *result = [TGAlertView alloc];
			result = [result initWithTitle:resultTitle
								   message:resultText
							 cancelButtonTitle:TGStr_Common_OK()
								 okButtonTitle:nil
							   completionBlock:nil];
			[result show];
			if (ok)
				[weakSelf reloadTapped];
		};
		void (^redeem)(bool) = ^(bool okPressed) {
			if (!okPressed)
				return;
			[[TGClient shared] applyGiftCode:code completion:applied];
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

@end

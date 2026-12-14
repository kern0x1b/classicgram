local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local reader = import("spec.reader", {rootdir = path.join(ROOT, "uigen")})
local checker = import("spec.checker", {rootdir = path.join(ROOT, "uigen")})
local screen = import("generator.screen", {rootdir = path.join(ROOT, "uigen")})
local registry = import("spec.registry", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function has(text, piece)
    return text:find(piece, 1, true) ~= nil
end

local function expect_has(text, piece, label)
    expect(has(text, piece), label, piece)
end

local function replace(source, old, new)
    local first, last = source:find(old, 1, true)
    expect(first ~= nil, "the fixture contains " .. old)
    if not first then
        return source
    end
    return source:sub(1, first - 1) .. new .. source:sub(last + 1)
end

local function refused(fn)
    local failure = nil
    try {
        function () fn() end,
        catch { function (errors) failure = errors or "refused" end }
    }
    return failure ~= nil
end

local function refused_with(fn, piece)
    local failure = nil
    try {
        function () fn() end,
        catch { function (errors) failure = tostring(errors) end }
    }
    return failure ~= nil and has(failure, piece)
end

local catalog, plugins = registry.catalog_with(checker.load_catalog(path.join(ROOT, "uigen", "schema", "catalog.json")), path.join(ROOT, "uigen", "tests", "fixtures", "plugins_header.json"))
local fixture = path.join(ROOT, "uigen", "tests", "fixtures", "venue.tsx")
local source = io.readfile(fixture)
local options = {fidelity = {settings_grouped_reload = {separator = "system", alignment = "system", link_highlight = "system", appear = "reload", untitled_header = 8, untitled_footer = 1, row_height = 44}}, plugins = plugins}

local function check_and_emit(text)
    local module = reader.parse_module(text, "venue.tsx")
    local report = checker.check_module(module, catalog, "venue.tsx")
    return report, function ()
        return screen.emit_screen(module, report, "Venue", options)
    end
end

local report, emit = check_and_emit(source)
expect(#report.errors == 0, "the fixture passes the checker", table.concat(report.errors, "; "))
local files = emit()

local content_h = files["UGVenueContent.h"]
local bridge_h = files["UGVenueBridge.h"]
local controller_h = files["UGVenueController.h"]
local controller_m = files["UGVenueController.m"]
expect(content_h ~= nil and bridge_h ~= nil and controller_h ~= nil and controller_m ~= nil, "the emitter writes the content, bridge and controller files")

expect_has(content_h, "@property (nonatomic, copy) NSString *addressText;", "the content holds the text field")
expect_has(content_h, "@property (nonatomic, assign) BOOL hasPoint;", "the content holds the bool field")
expect_has(content_h, "@property (nonatomic, assign) double latitude;", "the content holds the double field")
expect(not has(content_h, "deleteShown"), "the content leaves out the derived field")

expect_has(bridge_h, "- (UGVenueContent *)content;", "the bridge returns the content")
expect_has(bridge_h, "- (void)loadWithCompletion:(void (^)(NSError *error))completion;", "the bridge loads with a completion")
expect_has(bridge_h, "- (void)saveAddress:(NSString *)addressText latitude:(double)latitude longitude:(double)longitude hasPoint:(BOOL)hasPoint completion:(void (^)(NSError *error))completion;", "the save takes the args in contract order")
expect_has(bridge_h, "- (BOOL)deleteRowShownWithAddressText:(NSString *)addressText hasPoint:(BOOL)hasPoint;", "the derived value is a bridge getter")
expect_has(bridge_h, "- (void)setAddressText:(NSString *)value;", "the text delegate takes a string")
expect_has(bridge_h, "- (void)setPointOff;", "the off delegate takes no payload")
expect_has(bridge_h, "- (void)clearLocation;", "the destructive delegate takes no payload")
expect_has(bridge_h, "- (void)pickedLocation:(double)latitude longitude:(double)longitude;", "the navigation result is typed by the target's fields")

expect_has(controller_h, "@interface UGVenueController : UGTableScreenController", "the controller is a table screen controller")
expect_has(controller_h, "- (instancetype)initWithBridge:(id<UGVenueBridge>)bridge;", "the controller is built on the bridge")
expect_has(controller_h, "@property (nonatomic, weak) id<UGVenueBridge> bridge;", "the bridge is weak, so a controller that is its own bridge holds no cycle")
expect_has(controller_h, "- (instancetype)init;", "a subclass can be its own bridge and sets the bridge after init")
expect_has(controller_m, "- (instancetype)init {\n\treturn [self initWithBridge:nil];\n}", "init builds the controller without a bridge")
expect_has(controller_m, "self.ownedBridge = bridge;", "a bridge given to initWithBridge: is retained by the controller")
expect_has(controller_m, "self.bridge = bridge;", "the bridge given to initWithBridge: is the bridge in use")
expect_has(controller_m, "[NSException raise:NSInternalInconsistencyException format:@\"%@ has no bridge: pass one to initWithBridge:, or set bridge in init\", NSStringFromClass([self class])];", "a controller with no bridge fails when its view loads")

expect_has(controller_m, '#import "AcmeLocationPickerViewController.h"', "the navigation target is imported")
expect_has(controller_m, "UGTableScreen *screen = [UGTableScreen screenWithTitle:UGStr_Venue_Title() copiedText:nil fidelity:UGTableFidelityMake(UGTableSeparatorSystem, UGTableAlignmentSystem, UGTableLinkHighlightSystem, UGTableAppearReload, 8, 1, 44)];", "the screen takes the fidelity preset")
expect_has(controller_m, "style:UGTableStyleGrouped]", "the table style comes from the screen")
expect_has(controller_m, "rightBarItem.action = ^{ [weakSelf save]; };", "the right item calls save")
expect_has(controller_m, "rightBarItem.enabled = [self canSave];", "the right item is enabled by canSave")
expect_has(controller_m, "BOOL deleteShown = [self.bridge deleteRowShownWithAddressText:content.addressText hasPoint:content.hasPoint];", "the derived value is read from the bridge in the build")
expect_has(controller_m, '[UGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:content.addressText placeholder:UGStr_VenueSetup_AddressPlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setAddressText:text]; }]', "the text row is wired to the bridge")
expect_has(controller_m, "limitedToLength:96]", "the text row keeps its limit")
expect_has(controller_m, "fillingRow]", "the text row fills")
expect_has(controller_m, 'switchRowWithIdentifier:@"section2_row1" title:UGStr_VenueSetup_SetLocationOnMap() on:content.hasPoint changed:^(BOOL on) { if (on) { [weakSelf openLocationPicker]; } else { [weakSelf.bridge setPointOff]; [weakSelf refreshScreen]; } }]', "the switch opens the picker when on and clears the point when off")
expect_has(controller_m, 'componentRowWithIdentifier:@"section2_row2" height:160 data:[UGTableLocationMapData dataWithLatitude:content.latitude longitude:content.longitude]] tappedWith:^{ [weakSelf openLocationPicker]; }]', "the map row opens the picker")
expect_has(controller_m, "if (content.hasPoint) [section2 addRow:", "the map row is shown when there is a point")
expect_has(controller_m, "if (deleteShown) [screen addSection:section3];", "the delete section is shown when derived")
expect_has(controller_m, 'destructiveRowWithIdentifier:@"section3_row1" title:UGStr_VenueSetup_DeleteLocation() enabled:YES action:^{ [weakSelf.bridge clearLocation]; [weakSelf refreshScreen]; }]', "the destructive row clears the location")
expect_has(controller_m, "- (BOOL)canSave {\n\treturn !self.saving && self.loaded && !self.loadFailed;\n}", "canSave reads the load state and the saving flag")

expect_has(controller_m, "- (void)loadContent {", "the controller loads the content")
expect(not has(controller_m, "presentToastText"), "a failed load shows no toast, it shows the failure state")
local failed_load_report, failed_load_emit = check_and_emit(replace(mapped_text, 'load: {bridge: "loadWithCompletion"}', 'load: {bridge: "loadWithCompletion", failed: {toast: {key: "Venue.Title"}}}'))
expect(#failed_load_report.errors > 0 or refused(failed_load_emit), "a load with a failure toast is refused")
expect_has(controller_m, "strongSelf.loadErrorText = error.localizedDescription;", "a failed load keeps its error text for the failure state")
expect_has(controller_m, "strongSelf.loadFailed = NO;", "a successful load clears an earlier failure")
expect_has(controller_m, "screen.loadFailed = self.loadFailed;", "a screen with a load passes its failed state to the runtime")
expect_has(controller_m, "screen.loadRetryAction = ^{ [weakSelf loadContent]; };", "a screen with a load retries that load from the failure state")
local retry_report, retry_emit = check_and_emit(replace(mapped_text, 'failedWhen: dto.noticeShown}}>', 'failedWhen: dto.noticeShown}} hasMore={dto.isLoading} onLoadMore={delegate.loadNextPage} retryWhen={dto.noticeShown}>'))
expect(#retry_report.errors == 0, "a section with a retry row passes the checker", table.concat(retry_report.errors, "; "))
local retry_files = retry_emit()
expect_has(retry_files["UGVenueController.m"], "if (content.noticeShown) {", "a retry row is shown when the flag is set")
expect_has(retry_files["UGVenueController.m"], '[[UGTableRow linkRowWithIdentifier:@"section1_retry" title:[[UGTableKit environment] localizedRetry] tone:UGTableRowToneAccent action:^{ [weakSelf.bridge loadNextPage]; }] centred]];', "the retry row is a centred accent link that repeats the next page")
local retry_bad_report, retry_bad_emit = check_and_emit(replace(mapped_text, 'failedWhen: dto.noticeShown}}>', 'failedWhen: dto.noticeShown}} retryWhen={dto.noticeShown}>'))
expect(#retry_bad_report.errors > 0 or refused(retry_bad_emit), "a retry row without onLoadMore is refused")
expect_has(controller_m, "NSString *trimmedAddressText = [content.addressText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];", "the save trims the guarded text")
expect_has(controller_m, "if (!trimmedAddressText.length && content.hasPoint) {", "the guard checks the trimmed text and the flag")
expect_has(controller_m, "[[UGTableKit environment] presentAlertText:UGStr_VenueSetup_ErrorAddressEmpty_Text()];", "the guard alert is the alert text")
expect_has(controller_m, "[self.bridge saveAddress:trimmedAddressText latitude:content.latitude longitude:content.longitude hasPoint:content.hasPoint completion:^(NSError *error) {", "the save passes the trimmed text")
expect_has(controller_m, "[strongSelf.screen finishRequestWithSuccess:error == nil successPolicy:(UGTableRequestPolicyPop | UGTableRequestPolicyToast) failurePolicy:(UGTableRequestPolicyReload | UGTableRequestPolicyToast) errorText:(error == nil ? UGStr_Toast_VenueSaved() : UGStr_Toast_CouldNotSaveVenue())];", "the save result goes through the screen's policies")

expect_has(controller_m, "- (void)openLocationPicker {", "the picker opens from its own method")
expect_has(controller_m, "AcmeLocationPickerViewController *locationPicker = [[AcmeLocationPickerViewController alloc] initWithHasPoint:content.hasPoint latitude:content.latitude longitude:content.longitude];", "the picker is built from the contract init")
expect_has(controller_m, "locationPicker.onPicked = ^(double latitude, double longitude) {", "the picker result block takes the declared args")
expect_has(controller_m, '[weakSelf.bridge pickedLocation:latitude longitude:longitude];', "the picker result goes to the bridge")
expect_has(controller_m, "[self.navigationController pushViewController:locationPicker animated:YES];", "the picker is pushed")

for name, text in pairs(files) do
    expect(not has(text, "//") and not has(text, "/*"), "the generated " .. name .. " has no comments")
end

local function variant(old, new)
    local text = replace(source, old, new)
    local variant_report, variant_emit = check_and_emit(text)
    return variant_report, variant_emit
end

local _, style_emit = variant("maxLength={96} fill />", "maxLength={96} fill style={styles.field} />")
expect(refused(style_emit), "a style attribute is refused by the emitter")

local _, fidelity_emit = variant('fidelity="settings_grouped_reload"', "")
expect(refused(fidelity_emit), "a screen without fidelity is refused")

local _, preset_emit = variant('fidelity="settings_grouped_reload"', 'fidelity="no_such_preset"')
expect(refused(preset_emit), "an unknown fidelity preset is refused")

local _, table_emit = variant('tableStyle="grouped" ', "")
expect(refused(table_emit), "a screen without tableStyle is refused")

local missing_report = variant('to: "LocationPicker", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}, off', 'to: "Missing", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}, off')
expect(#missing_report.errors > 0, "an undeclared navigate target is a checker error")

local success_report, success_emit = variant('success: {pop: true, toast: {key: "Toast.VenueSaved"}}', 'success: "toast"')
expect(#success_report.errors == 0 and refused(success_emit), "a save success that is not pop is refused by the emitter")

local failure_report, failure_emit = variant('failure: {toast: {key: "Toast.CouldNotSaveVenue"}}', 'failure: "none"')
expect(#failure_report.errors == 0 and refused(failure_emit), "a save failure without a toast is refused by the emitter")

local image_report, image_emit = variant('<Section footer={{key: "VenueSetup.Text"}}>', '<Section footer={{key: "VenueSetup.Text"}}><Image source="x" />')
expect(#image_report.errors == 0 and refused(image_emit), "an element outside the table rows is refused by the emitter")


local returns_report, returns_emit = variant("maxLength={96} fill />", 'maxLength={96} fill returns="next" />')
expect(#returns_report.errors == 0, "a next return key passes the checker", table.concat(returns_report.errors, "; "))
expect_has(returns_emit()["UGVenueController.m"], "returningToNext]", "a next return key is a row property")

local bad_returns_report = variant("maxLength={96} fill />", 'maxLength={96} fill returns="later" />')
expect(#bad_returns_report.errors > 0, "an unknown return key is a checker error")

do
	local capitalization_report, capitalization_emit = variant("maxLength={96} fill />", 'maxLength={96} fill capitalization="words" />')
	expect(#capitalization_report.errors == 0, "a capitalization passes the checker", table.concat(capitalization_report.errors, "; "))
	expect_has(capitalization_emit()["UGVenueController.m"], "capitalizedAs:UGTableTextCapitalizationWords]", "a capitalization is a row property")

	local bad_capitalization_report = variant("maxLength={96} fill />", 'maxLength={96} fill capitalization="loud" />')
	expect(#bad_capitalization_report.errors > 0, "an unknown capitalization is a checker error")

	local text_style_report, text_style_emit = variant("maxLength={96} fill />", 'maxLength={96} fill textStyle="bold15" />')
	expect(#text_style_report.errors == 0, "a text style passes the checker", table.concat(text_style_report.errors, "; "))
	expect_has(text_style_emit()["UGVenueController.m"], "styledTextWith:UGTableTextStyleBold15]", "a text style is a row property")

	local bad_text_style_report = variant("maxLength={96} fill />", 'maxLength={96} fill textStyle="bold99" />')
	expect(#bad_text_style_report.errors > 0, "an unknown text style is a checker error")
end

local input_report, input_emit = variant("maxLength={96} fill />", "maxLength={96} fill secure={dto.hasPoint} numeric={dto.hasPoint} email={dto.hasPoint} exact disabled={dto.hasPoint} focus onSubmit={delegate.clearLocation} />")
expect(#input_report.errors == 0, "the text field options pass the checker", table.concat(input_report.errors, "; "))
do
	local blur_report, blur_emit = variant("maxLength={96} fill />", "maxLength={96} fill onBlur={delegate.clearLocation} />")
	expect(#blur_report.errors == 0, "a text field with onBlur passes the checker", table.concat(blur_report.errors, "; "))
	expect_has(blur_emit()["UGVenueController.m"], "blurredWith:", "a text field's onBlur chains blurredWith:")
end
local input_controller = input_emit()["UGVenueController.m"]
expect_has(input_controller, "numeric:content.hasPoint secure:content.hasPoint changed:", "the text field takes its numeric and secure flags from the content")
expect_has(input_controller, "emailKeyboardWhen:content.hasPoint]", "the text field takes its email keyboard from the content")
expect_has(input_controller, "disabledWhen:content.hasPoint]", "the text field is disabled from the content")
expect_has(input_controller, "withoutCorrection]", "an exact text field turns autocorrection off")
expect_has(input_controller, "focusingOnShow]", "a focused text field takes the focus on show")
expect_has(input_controller, "submittingWith:^{", "the submit event is the text field's return action")

do
    local multiline_report, multiline_emit = variant("maxLength={96} fill />", "multiline />")
    expect(#multiline_report.errors == 0, "a multiline text field passes the checker", table.concat(multiline_report.errors, "; "))
    expect_has(multiline_emit()["UGVenueController.m"], "multilineWhen:YES]", "a multiline text field is a multiline row")

    local multiline_bind_report, multiline_bind_emit = variant("maxLength={96} fill />", "multiline={dto.hasPoint} />")
    expect(#multiline_bind_report.errors == 0, "a multiline flag from the content passes the checker", table.concat(multiline_bind_report.errors, "; "))
    expect_has(multiline_bind_emit()["UGVenueController.m"], "multilineWhen:content.hasPoint]", "a multiline flag can come from the content")

    local multiline_refused_report = variant("maxLength={96} fill />", "multiline maxLength={96} />")
    expect(#multiline_refused_report.errors > 0, "a multiline text field refuses a maxLength it would ignore")
end

local binding_report, binding_emit = variant('placeholder={{key: "VenueSetup.AddressPlaceholder"}}', "placeholder={dto.addressText}")
expect(#binding_report.errors == 0 and has(binding_emit()["UGVenueController.m"], "placeholder:content.addressText "), "a text field placeholder can be a text binding")

local exact_off_report, exact_off_emit = variant("maxLength={96} fill />", "maxLength={96} fill exact={false} />")
expect(#exact_off_report.errors == 0 and refused(exact_off_emit), "an exact field that is false is refused by the emitter")

local focus_bound_report, focus_bound_emit = variant("maxLength={96} fill />", "maxLength={96} fill focus={dto.hasPoint} />")
expect(#focus_bound_report.errors == 0 and not refused(focus_bound_emit), "a focus that is a bool binding is accepted")
expect_has(focus_bound_emit()["UGVenueController.m"] or "", "focusingOnShowWhen:", "a bound focus is a conditional focus")

local submit_bound_report = variant("maxLength={96} fill />", "maxLength={96} fill onSubmit={dto.hasPoint} />")
expect(#submit_bound_report.errors > 0, "a submit event that is a binding is a checker error")

local secure_text_report = variant("maxLength={96} fill />", 'maxLength={96} fill secure="yes" />')
expect(#secure_text_report.errors > 0, "a secure flag that is text is a checker error")

local list_text = [[
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {rows: {list: "item"}},
  item: {key: "text", title: "text", userId: "int64", flag: "bool"},
  load: {bridge: "loadWithCompletion"},
  save: {bridge: "saveRows", args: [], success: {pop: true}, failure: {toast: {key: "Toast.CouldNotSaveVenue"}}},
};

export default (
  <Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <Section>
      <FlatList data={dto.rows} keyExtractor="userId">
        <Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />
      </FlatList>
    </Section>
  </Screen>
);
]]
local list_report, list_emit = check_and_emit(list_text)
expect(#list_report.errors == 0, "a list spec passes the checker", table.concat(list_report.errors, "; "))
local list_files = list_emit()
expect_has(list_files["UGVenueBridge.h"], "@protocol UGVenueItem <NSObject>", "a list's items are a typed protocol in the bridge header")
expect_has(list_files["UGVenueBridge.h"], "@property (nonatomic, readonly, assign) long long userId;", "an int64 item field is a readonly property")
expect_has(list_files["UGVenueBridge.h"], "@property (nonatomic, readonly, copy) NSString *title;", "a text item field is a readonly copy property")
expect_has(list_files["UGVenueContent.h"], "@property (nonatomic, copy) NSArray *rows;", "a list content field is an NSArray")
expect_has(list_files["UGVenueController.m"], "for (id<UGVenueItem> item in content.rows) {", "a FlatList loops over the content list")
expect_has(list_files["UGVenueController.m"], '[NSString stringWithFormat:@"section1_%lld", (long long)item.userId]', "each row is identified by its item key")
expect_has(list_files["UGVenueController.m"], "title:item.title detail:item.key action:^{ [weakSelf.bridge tapRow]; [weakSelf refreshScreen]; }]];", "a list row reads its item fields")

local bad_key_report, bad_key_emit = check_and_emit(replace(list_text, 'keyExtractor="userId"', 'keyExtractor="flag"'))
expect(#bad_key_report.errors == 0 and refused(bad_key_emit), "a keyExtractor that is a bool is refused by the emitter")

local select_text = replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="checkmark" value={item.selected} onPress={{select: true}} />')
local select_report, select_emit = check_and_emit(select_text)
expect(#select_report.errors == 0, "a select row passes the checker", table.concat(select_report.errors, "; "))
local select_files = select_emit()
expect_has(select_files["UGVenueBridge.h"], "- (void)selectItem:(id<UGVenueItem>)item;", "a select row sends its item to the bridge")
expect_has(select_files["UGVenueBridge.h"], "@property (nonatomic, readonly, assign) BOOL selected;", "every item has a selected state")
expect_has(select_files["UGVenueController.m"], [=[[[[UGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];]=], "a checkmark row is a plain value row, checked by its item and tapped to select it")
expect(not has(select_files["UGVenueController.m"], "UGTableRow actionRowWithIdentifier"), "a checkmark row is never a plate action row")

local status_report, status_emit = check_and_emit(replace(list_text, "<Section>", '<Section status={{loading: {key: "Common.Loading"}, empty: {key: "Common.Empty"}}}>'))
expect(#status_report.errors == 0, "a section status passes the checker", table.concat(status_report.errors, "; "))
local status_controller = status_emit()["UGVenueController.m"]
expect_has(status_controller, "section1.loading = !self.loaded && !self.loadFailed;", "a section with a status is loading until the load returns")
expect_has(status_controller, "section1.loadFailed = self.loadFailed;", "a section with a status shows a failed load")
expect_has(status_controller, "section1.loadingFooter = UGStr_Common_Loading();", "a loading status is a localized footer")
expect_has(status_controller, "section1.emptyFooter = UGStr_Common_Empty();", "an empty status is a localized footer")

local avatar_row = '<Cell title={item.title} subtitle={item.key} accessory="avatar" userId={item.userId} onPress={{select: true}} />'
local avatar_report, avatar_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', avatar_row))
expect(#avatar_report.errors == 0, "an avatar row passes the checker", table.concat(avatar_report.errors, "; "))
expect_has(avatar_emit()["UGVenueController.m"], [=[[section1 addRow:[[UGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] title:item.title subtitle:item.key action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] withImageSource:[AcmeAvatarRowImage userAvatarWithUserId:item.userId]]];]=], "an avatar row takes its subtitle and a user image source")
do
local copy_report, copy_emit = check_and_emit(replace(replace(list_text, '<Screen title={{key: "Venue.Title"}}', '<Screen copied={{key: "Venue.Title"}} title={{key: "Venue.Title"}}'), '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} detail={item.key} copy />'))
expect(#copy_report.errors == 0, "a copying value Cell passes the checker", table.concat(copy_report.errors, "; "))
local copy_controller = copy_emit()["UGVenueController.m"]
expect_has(copy_controller, "detail:item.key copyable:YES]", "a value Cell can copy its detail on tap")
expect_has(copy_controller, "copiedText:UGStr_Venue_Title()", "a Screen names its copied indicator text")
local copy_tap_report, copy_tap_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} detail={item.key} copy onPress={delegate.tapRow} />'))
expect(#copy_tap_report.errors == 0 and refused(copy_tap_emit), "a copying Cell with a tap is refused")
local badge_report, badge_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} subtitle={item.key} accessory="avatar" userId={item.userId} value={item.selected} badge={item.userId} onPress={{select: true}} onDismiss={{select: true}} />'))
expect(#badge_report.errors == 0, "an avatar Cell with a badge and a dismiss passes the checker", table.concat(badge_report.errors, "; "))
local badge_controller = badge_emit()["UGVenueController.m"]
expect_has(badge_controller, "checkedWhen:item.selected] withUnreadBadge:(NSInteger)item.userId]", "an avatar Cell takes an unread badge count")
expect_has(badge_controller, "dismissedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]", "a Cell takes a dismiss cross")
do
local dismiss_report, dismiss_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} subtitle={item.key} accessory="avatar" userId={item.userId} value={item.selected} onPress={{select: true}} onDismiss={{dismiss: true}} />'))
expect(#dismiss_report.errors == 0, "a dismiss that carries the row model passes the checker", table.concat(dismiss_report.errors, "; "))
local dismiss_files = dismiss_emit()
expect_has(dismiss_files["UGVenueController.m"], "dismissedWith:^{ [weakSelf.bridge dismissItem:item]; }]", "a dismiss event hands the row to the bridge")
end
local gap_report, gap_emit = check_and_emit(replace(list_text, '<Section', '<Section editingHeaderGap={18}'))
expect(#gap_report.errors == 0, "a Section editing header gap passes the checker", table.concat(gap_report.errors, "; "))
expect_has(gap_emit()["UGVenueController.m"], "section1.editingHeaderGap = 18;", "a Section can grow its header while editing")
end
local chat_report, chat_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="avatar" chatId={item.userId} onPress={{select: true}} />'))
expect(#chat_report.errors == 0, "a chat avatar row passes the checker", table.concat(chat_report.errors, "; "))
expect_has(chat_emit()["UGVenueController.m"], "withImageSource:[AcmeAvatarRowImage chatAvatarWithChatId:item.userId]", "an avatar row bound to a chat id takes a chat image source")
local both_report, both_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="avatar" userId={item.userId} chatId={item.userId} onPress={{select: true}} />'))
expect(#both_report.errors == 0 and refused(both_emit), "an avatar row with both a user and a chat id is refused by the emitter")
local stray_report, stray_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} subtitle={item.key} accessory="switch" value={item.selected} onValueChange={delegate.tapRow} />'))
expect(#stray_report.errors == 0 and refused(stray_emit), "a subtitle on a switch cell is refused by the emitter")
local subtitle_report, subtitle_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} subtitle={item.key} onPress={delegate.tapRow} />'))
expect(#subtitle_report.errors == 0, "a plain subtitle row passes the checker", table.concat(subtitle_report.errors, "; "))
expect_has(subtitle_emit()["UGVenueController.m"], [=[[section1 addRow:[UGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] title:item.title subtitle:item.key action:^{ [weakSelf.bridge tapRow]; [weakSelf refreshScreen]; }]];]=], "a plain subtitle row is a subtitle row with its action")
local subtitle_styled_report, subtitle_styled_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} subtitle={item.key} accessory="disclosure" titleStyle="bold17" detailStyle="system" detailLines={1} onPress={delegate.tapRow} />'))
expect(#subtitle_styled_report.errors == 0, "a disclosure subtitle row passes the checker", table.concat(subtitle_styled_report.errors, "; "))
expect_has(subtitle_styled_emit()["UGVenueController.m"], "subtitleRowWithIdentifier:[NSString stringWithFormat:@\"section1_%lld\", (long long)item.userId] title:item.title subtitle:item.key action:^{ [weakSelf.bridge tapRow]; [weakSelf refreshScreen]; }] styledWithTitleStyle:UGTableTextStyleBold17 detailStyle:UGTableTextStyleSystem detailLines:1 disclosed:YES]", "a disclosure subtitle row is styled and disclosed")
local subtitle_no_action_report, subtitle_no_action_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} subtitle={item.key} />'))
expect(#subtitle_no_action_report.errors == 0 and not refused(subtitle_no_action_emit), "a subtitle row without onPress has no action")
local subtitle_disclosure_report, subtitle_disclosure_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} subtitle={item.key} accessory="disclosure" />'))
expect(#subtitle_disclosure_report.errors == 0 and refused(subtitle_disclosure_emit), "a disclosure subtitle row without onPress is refused by the emitter")

local pick_report, pick_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={{pick: true}} />'))
expect(#pick_report.errors == 0, "a pick row passes the checker", table.concat(pick_report.errors, "; "))
local pick_files = pick_emit()
expect_has(pick_files["UGVenueController.h"], "@property (nonatomic, copy) void (^onPick)(id<UGVenueItem> item);", "a controller with a pick exposes a typed onPick block")
expect_has(pick_files["UGVenueController.m"], "action:^{ [weakSelf pickItem:item]; }]];", "a pick row calls pickItem: with its item")
expect_has(pick_files["UGVenueController.m"], "- (void)pickItem:(id<UGVenueItem>)item {", "pickItem: is implemented with the item type")
expect_has(pick_files["UGVenueController.m"], "\t[self.navigationController popViewControllerAnimated:YES];\n\tif (pick)\n\t\tpick(item);", "a pick pops first and then calls onPick")
expect(not has(list_files["UGVenueController.h"], "onPick"), "a controller without a pick has no onPick block")

local styled_report, styled_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="checkmark" value={item.selected} titleStyle="bold17" onPress={{select: true}} />'))
expect(#styled_report.errors == 0, "a bold checkmark row passes the checker", table.concat(styled_report.errors, "; "))
expect_has(styled_emit()["UGVenueController.m"], "[[[[UGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@\"section1_%lld\", (long long)item.userId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:UGTableTextStyleBold17 detailStyle:UGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:item.selected]];", "a bold title style is set on a checkmark value row before it is checked")
local styled_bad_report, styled_bad_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="checkmark" value={item.selected} titleStyle="regular24" onPress={{select: true}} />'))
expect(#styled_bad_report.errors == 0, "a regular24 checkmark row passes the checker", table.concat(styled_bad_report.errors, "; "))
expect_has(styled_bad_emit()["UGVenueController.m"], "styledWithTitleStyle:UGTableTextStyleRegular24 detailStyle:UGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:item.selected]];", "a checkmark row takes any title style")
local styled_disclosure_report, styled_disclosure_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} detail={item.key} accessory="disclosure" titleStyle="bold17" detailStyle="regular16" detailLines={2} onPress={delegate.tapRow} />'))
expect(#styled_disclosure_report.errors == 0, "a disclosure row with its own styles passes the checker", table.concat(styled_disclosure_report.errors, "; "))
expect_has(styled_disclosure_emit()["UGVenueController.m"], "styledWithTitleStyle:UGTableTextStyleBold17 detailStyle:UGTableTextStyleRegular16 detailLines:2 disclosed:NO]", "a disclosure row sets the styles it is given")

local detailed_report, detailed_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} detail={item.key} accessory="checkmark" value={item.selected} onPress={{pick: true}} />'))
expect(#detailed_report.errors == 0, "a checkmark row with a detail passes the checker", table.concat(detailed_report.errors, "; "))
expect_has(detailed_emit()["UGVenueController.m"], "title:item.title detail:item.key copyable:NO]", "a checkmark row keeps its detail")

local stray_detail_report, stray_detail_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} detail={item.key} accessory="avatar" userId={item.userId} onPress={delegate.tapRow} />'))
expect(#stray_detail_report.errors == 0 and refused(stray_detail_emit), "a detail on a cell that is neither disclosure nor checkmark is refused by the emitter")

local destructive_select_report, destructive_select_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} destructive onPress={{select: true}} />'))
expect(#destructive_select_report.errors == 0, "a destructive select row passes the checker", table.concat(destructive_select_report.errors, "; "))
local destructive_select_controller = destructive_select_emit()["UGVenueController.m"]
expect_has(destructive_select_controller, 'destructiveRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]', "a destructive row in a list selects its item")
expect(not has(destructive_select_controller, "destructiveRowWithIdentifier:@\"section1_row1\""), "a destructive row in a list is never a static row")

local reveal_screen = '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">'
local reveal_report, reveal_emit = check_and_emit(replace(list_text, reveal_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" revealsChecked>'))
expect(#reveal_report.errors == 0, "a screen that reveals its checked row passes the checker", table.concat(reveal_report.errors, "; "))
expect_has(reveal_emit()["UGVenueController.m"], "screen.revealsChecked = YES;", "a screen that reveals its checked row sets the flag")
local no_reveal_files = list_emit()
expect(not has(no_reveal_files["UGVenueController.m"], "revealsChecked"), "a screen without the flag leaves it off")
local reveal_bad_report, reveal_bad_emit = check_and_emit(replace(list_text, reveal_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" revealsChecked={false}>'))
expect(#reveal_bad_report.errors == 0 and refused(reveal_bad_emit), "revealsChecked false is refused by the emitter")

local heading_text = replace(replace(list_text, 'content: {rows: {list: "item"}},', 'content: {rows: {list: "item"}, heading: "text"},\n  derived: {heading: {bridge: "heading", args: []}},'), '<Screen title={{key: "Venue.Title"}}', '<Screen title={dto.heading}')
local heading_report, heading_emit = check_and_emit(heading_text)
expect(#heading_report.errors == 0, "a derived screen title passes the checker", table.concat(heading_report.errors, "; "))
expect_has(heading_emit()["UGVenueController.m"], "screenWithTitle:heading copiedText:nil", "a screen title can be a derived text")
expect_has(heading_emit()["UGVenueBridge.h"], "- (NSString *)heading;", "a derived screen title is a bridge method")

local bar_screen = '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">'
local dismiss_report, dismiss_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" leftItem={{title: {key: "Common.Cancel"}, onPress: {dismiss: true}}}>'))
expect(#dismiss_report.errors == 0, "a left item that dismisses passes the checker", table.concat(dismiss_report.errors, "; "))
expect_has(dismiss_emit()["UGVenueController.m"], "screen.leftBarItems = @[ leftBarItem ];", "a left item is a left bar item")
expect_has(dismiss_emit()["UGVenueController.m"], "leftBarItem.action = ^{ [weakSelf.navigationController.presentingViewController dismissViewControllerAnimated:YES completion:nil]; };", "a dismissing left item dismisses the presenting controller")
local left_call_report, left_call_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelTapped}}>'))
expect(#left_call_report.errors == 0, "a left item that calls the bridge passes the checker", table.concat(left_call_report.errors, "; "))
expect_has(left_call_emit()["UGVenueController.m"], "leftBarItem.action = ^{ [weakSelf.bridge cancelTapped]; [weakSelf refreshScreen]; };", "a left item calls its bridge method")
expect_has(left_call_emit()["UGVenueBridge.h"], "- (void)cancelTapped;", "the bridge method of a left item is declared")
local right_call_report, right_call_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" rightItem={{title: {key: "Common.Done"}, onPress: delegate.donePicker, enabled: true}}>'))
expect(#right_call_report.errors == 0, "a right item that calls the bridge passes the checker", table.concat(right_call_report.errors, "; "))
expect_has(right_call_emit()["UGVenueController.m"], "rightBarItem.action = ^{ [weakSelf.bridge donePicker]; [weakSelf refreshScreen]; };", "a right item calls its bridge method")
local left_enabled_report, left_enabled_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" leftItem={{title: {key: "Common.Cancel"}, onPress: {dismiss: true}, enabled: true}}>'))
expect(#left_enabled_report.errors == 0, "a left item with an enabled flag passes the checker", table.concat(left_enabled_report.errors, "; "))
expect_has(left_enabled_emit()["UGVenueController.m"], "leftBarItem.enabled = YES;", "a left item sets the enabled flag it is given")
local left_unknown_report, left_unknown_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" leftItem={{title: {key: "Common.Cancel"}, onPress: {dismiss: true}, colour: true}}>'))
expect(#left_unknown_report.errors == 0 and refused(left_unknown_emit), "a left item with an unknown key is refused by the emitter")

local SEVERAL_LEFT = 'leftItems={[{title: {key: "Common.Cancel"}, onPress: delegate.cancelTapped, visible: dto.showsCancel}, {title: {key: "Common.Edit"}, onPress: {dismiss: true}}]}'
local SEVERAL_RIGHT = 'rightItems={[{title: {key: "Common.Add"}, onPress: delegate.addTapped, bold: false}, {title: {key: "Common.Done"}, onPress: delegate.donePicker, enabled: dto.isEditing}]}'
local bar_items_text = io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "bar_items.tsx"))
local bar_items_module = reader.parse_module(bar_items_text, "bar_items.tsx")
local bar_items_report = checker.check_module(bar_items_module, catalog, "bar_items.tsx")
expect(#bar_items_report.errors == 0, "the several bar items fixture passes the checker", table.concat(bar_items_report.errors, "; "))
local bar_items_files = screen.emit_screen(bar_items_module, bar_items_report, "BarItems", options)
local bar_items_golden = path.join(ROOT, "uigen", "tests", "golden", "bar_items")
local bar_items_names = reader.sorted_keys(bar_items_files)
expect(#os.files(path.join(bar_items_golden, "*")) == #bar_items_names, "the bar items golden directory holds exactly the emitted files")
for _, name in ipairs(bar_items_names) do
    local golden = path.join(bar_items_golden, name)
    expect(os.isfile(golden) and io.readfile(golden) == bar_items_files[name], "the several bar items controller output is its golden copy", name)
end
local bar_controller = bar_items_files["UGBarItemsController.m"]
expect_has(bar_controller, "screen.leftBarItems = @[ leftBarItem1, leftBarItem2 ];", "several left items are one array in order")
expect_has(bar_controller, "screen.rightBarItems = @[ rightBarItem1, rightBarItem2 ];", "several right items are one array in order")
expect_has(bar_controller, "rightBarItem1.bold = NO;", "a right item keeps an explicit bold false")
expect_has(bar_controller, "rightBarItem2.bold = YES;", "a right item is bold by default")
expect(not has(bar_controller, "leftBarItem2.bold"), "a left item is not bold by default")
expect_has(bar_controller, "leftBarItem1.hidden = !(content.showsCancel);", "a visible binding hides a left item when it is false")
expect_has(bar_controller, "rightBarItem2.enabled = content.isEditing;", "an enabled binding reaches the right item")
local one_right_report, one_right_emit = check_and_emit(replace(bar_items_text, SEVERAL_RIGHT, 'rightItems={[{title: {key: "Common.Done"}, onPress: delegate.donePicker}]}'))
expect(#one_right_report.errors == 0 and refused(one_right_emit), "a rightItems list of one bar item is refused by the emitter")
local one_left_report, one_left_emit = check_and_emit(replace(bar_items_text, SEVERAL_LEFT, 'leftItems={[{title: {key: "Common.Edit"}, onPress: {dismiss: true}}]}'))
expect(#one_left_report.errors == 0 and refused(one_left_emit), "a leftItems list of one bar item is refused by the emitter")
local both_right_report, both_right_emit = check_and_emit(replace(bar_items_text, SEVERAL_RIGHT, 'rightItem={{title: {key: "Common.Done"}, onPress: delegate.donePicker}} ' .. SEVERAL_RIGHT))
expect(#both_right_report.errors == 0 and refused(both_right_emit), "rightItem and rightItems together are refused by the emitter")

local SEARCH_BAR = '<SearchBar placeholder={{key: "Common.Search"}} onChangeText={delegate.search} />'
local SEGMENTED = '<Segmented items={dto.tabs} selected={dto.selected} onChange={delegate.pickTab} placement="header" style="pillTabs" touch="down" />'

local function with_top(element, tabs_type, selected_type)
    local text = replace(list_text, 'content: {rows: {list: "item"}},', 'content: {rows: {list: "item"}, tabs: "' .. tabs_type .. '", selected: "' .. selected_type .. '"},')
    return replace(text, "<Section>", element .. "\n    <Section>")
end

local search_report, search_emit = check_and_emit(with_top(SEARCH_BAR, "object", "int"))
expect(#search_report.errors == 0, "a search bar passes the checker", table.concat(search_report.errors, "; "))
local search_files = search_emit()
expect_has(search_files["UGVenueController.m"], "screen.searchPlaceholder = UGStr_Common_Search();", "a search bar sets its placeholder")
expect_has(search_files["UGVenueController.m"], "screen.searchChanged = ^(NSString *text) { [weakSelf.bridge search:text]; };", "a search bar sends its text to the bridge")
expect_has(search_files["UGVenueBridge.h"], "- (void)search:(NSString *)value;", "the search text delegate takes a string")
local search_missing_report = check_and_emit(with_top(replace(SEARCH_BAR, " onChangeText={delegate.search}", ""), "object", "int"))
expect(#search_missing_report.errors > 0, "a search bar without onChangeText is a checker error")
local search_twice_report, search_twice_emit = check_and_emit(with_top(SEARCH_BAR .. "\n    " .. SEARCH_BAR, "object", "int"))
expect(#search_twice_report.errors == 0 and refused(search_twice_emit), "a screen with two search bars is refused by the emitter")

local segmented_report, segmented_emit = check_and_emit(with_top(SEGMENTED, "object", "int"))
expect(#segmented_report.errors == 0, "a segmented control bound to an object field passes the checker", table.concat(segmented_report.errors, "; "))
local segmented_files = segmented_emit()
local segmented_controller = segmented_files["UGVenueController.m"]
expect_has(segmented_controller, "screen.segmentedTitles = content.tabs;", "the segmented titles are the bound object")
expect_has(segmented_controller, "screen.segmentedSelected = content.selected;", "the segmented selection is the bound int")
expect_has(segmented_controller, "screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge pickTab:value]; };", "a segmented change sends its index to the bridge")
expect_has(segmented_controller, "screen.segmentedStyle = UGSegmentedStylePillTabs;", "the pill tabs style is set")
expect_has(segmented_controller, "screen.segmentedTouchDown = YES;", "a down touch is set")
expect_has(segmented_files["UGVenueBridge.h"], "- (void)pickTab:(NSInteger)value;", "the segmented delegate takes an integer")
expect(not has(segmented_controller, "segmentedInTop"), "a header segmented control is not in the top bar")
do
local segmented_texts_report, segmented_texts_emit = check_and_emit(with_top(SEGMENTED, "texts", "int"))
expect(#segmented_texts_report.errors == 0, "a segmented control bound to a texts field passes the checker", table.concat(segmented_texts_report.errors, "; "))
expect_has(segmented_texts_emit()["UGVenueController.m"], "screen.segmentedTitles = content.tabs;", "the segmented titles are the bound texts")
local segmented_text_bad_report, segmented_text_bad_emit = check_and_emit(with_top(SEGMENTED, "text", "int"))
expect(#segmented_text_bad_report.errors == 0 and refused(segmented_text_bad_emit), "a segmented control bound to a text field is refused by the emitter")
end
local segmented_top_report, segmented_top_emit = check_and_emit(with_top(replace(SEGMENTED, 'placement="header" style="pillTabs" touch="down"', 'placement="top" style="buttonGroup" touch="up"'), "object", "int"))
expect(#segmented_top_report.errors == 0, "a top segmented control passes the checker", table.concat(segmented_top_report.errors, "; "))
local segmented_top_controller = segmented_top_emit()["UGVenueController.m"]
expect_has(segmented_top_controller, "screen.segmentedInTop = YES;", "a top segmented control is in the top bar")
expect_has(segmented_top_controller, "screen.segmentedStyle = UGSegmentedStyleButtonGroup;", "the button group style is set")
expect(not has(segmented_top_controller, "segmentedTouchDown"), "an up touch leaves the touch down flag off")
do
local segmented_bar_report, segmented_bar_emit = check_and_emit(with_top(replace(SEGMENTED, 'placement="header" style="pillTabs" touch="down"', 'placement="bar" background="scope" inset={6} shownAbove={2} divided={true} style="scopePlates" touch="down"'), "object", "int"))
expect(#segmented_bar_report.errors == 0, "a bar segmented control passes the checker", table.concat(segmented_bar_report.errors, "; "))
local segmented_bar_controller = segmented_bar_emit()["UGVenueController.m"]
expect_has(segmented_bar_controller, "screen.segmentedInBar = YES;\n\tscreen.segmentedBarBackground = UGSegmentedBarBackgroundScope;\n\tscreen.segmentedBarInset = 6;\n\tscreen.segmentedShownAbove = 2;", "a bar segmented control sets its background, inset and count above")
expect_has(segmented_bar_controller, "screen.segmentedDivided = YES;", "a divided scope plates control is divided")
local bottom_report, bottom_emit = check_and_emit(with_top(replace(SEGMENTED, 'placement="header" style="pillTabs" touch="down"', 'placement="bar" edge="bottom" background="plate" inset={10} style="buttonGroup" touch="down"'), "object", "int"))
expect(#bottom_report.errors == 0, "a bottom bar segmented control passes the checker", table.concat(bottom_report.errors, "; "))
expect_has(bottom_emit()["UGVenueController.m"], "screen.segmentedInBar = YES;\n\tscreen.segmentedAtBottom = YES;", "an edge of bottom puts the bar under the table")
local segmented_bar_bad_report, segmented_bar_bad_emit =check_and_emit(with_top(replace(SEGMENTED, 'placement="header" style="pillTabs" touch="down"', 'placement="bar" style="scopePlates" touch="down"'), "object", "int"))
expect(#segmented_bar_bad_report.errors == 0 and refused(segmented_bar_bad_emit), "a bar segmented control without a background is refused by the emitter")
end
local segmented_text_report, segmented_text_emit = check_and_emit(with_top(SEGMENTED, "text", "int"))
expect(#segmented_text_report.errors == 0 and refused(segmented_text_emit), "a segmented control bound to a text field is refused by the emitter")
local segmented_selected_report = check_and_emit(with_top(SEGMENTED, "object", "text"))
expect(#segmented_selected_report.errors > 0, "a segmented selection that is not an int is a checker error")
local segmented_string_report = check_and_emit(with_top(replace(SEGMENTED, "items={dto.tabs}", 'items="tabs"'), "object", "int"))
expect(#segmented_string_report.errors > 0, "a segmented items string is a checker error")
local segmented_delegate_report = check_and_emit(with_top(replace(SEGMENTED, "items={dto.tabs}", "items={delegate.pickTab}"), "object", "int"))
expect(#segmented_delegate_report.errors > 0, "a segmented items delegate is a checker error")
local segmented_style_report = check_and_emit(with_top(replace(SEGMENTED, 'style="pillTabs"', 'style="plain"'), "object", "int"))
expect(#segmented_style_report.errors > 0, "an unknown segmented style is a checker error")
local segmented_twice_report, segmented_twice_emit = check_and_emit(with_top(SEGMENTED .. "\n    " .. SEGMENTED, "object", "int"))
expect(#segmented_twice_report.errors == 0 and refused(segmented_twice_emit), "a screen with two segmented controls is refused by the emitter")

local CLEAR_ROW = '<Cell title={{key: "VenueSetup.DeleteLocation"}} destructive onPress={delegate.clearLocation} />'
local CONFIRMED_REQUEST = '<Cell title={{key: "VenueSetup.DeleteLocation"}} destructive onPress={{request: {call: delegate.clearLocation, onSuccess: ["reload", "pop"], onFailure: ["alert"], alert: {key: "Common.Save"}, confirm: {title: {key: "VenueSetup.DeleteLocation"}, message: {key: "Common.Save"}, button: {key: "Common.Save"}}}}} />'
local confirmed_report, confirmed_emit = check_and_emit(replace(source, CLEAR_ROW, CONFIRMED_REQUEST))
expect(#confirmed_report.errors == 0, "a confirmed request passes the checker", table.concat(confirmed_report.errors, "; "))
local confirmed_files = confirmed_emit()
expect_has(confirmed_files["UGVenueBridge.h"], "- (void)clearLocationWithCompletion:(void (^)(BOOL success))completion;", "a request without a payload takes a completion")
expect_has(confirmed_files["UGVenueController.m"], 'action:^{ [weakSelf.screen confirmWithTitle:UGStr_VenueSetup_DeleteLocation() message:UGStr_Common_Save() button:UGStr_Common_Save() perform:^{ [weakSelf.bridge clearLocationWithCompletion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:(UGTableRequestPolicyReload | UGTableRequestPolicyPop) failurePolicy:UGTableRequestPolicyAlert errorText:UGStr_Common_Save()]; }]; }]; }', "a confirmed request asks first, then finishes with its policies")
do
local titled_report, titled_emit = check_and_emit(replace(source, CLEAR_ROW, '<Cell title={{key: "VenueSetup.DeleteLocation"}} destructive onPress={{request: {call: delegate.clearLocation, onSuccess: ["reload"], resultTitle: {key: "VenueSetup.DeleteLocation"}}}} />'))
expect(#titled_report.errors == 0, "a request with a result title passes the checker", table.concat(titled_report.errors, "; "))
local titled_files = titled_emit()
expect_has(titled_files["UGVenueBridge.h"], "- (void)clearLocationWithCompletion:(void (^)(BOOL success, NSString *message))completion;", "a titled result makes the call complete with a message")
expect_has(titled_files["UGVenueController.m"], "^(BOOL success, NSString *message) { [weakSelf.screen presentResultWithTitle:UGStr_VenueSetup_DeleteLocation() message:message]; [weakSelf.screen finishRequestWithSuccess:success", "the message is shown in an alert with the result title before the policies run")
end
local PROMPT_REQUEST = '<Cell title={{key: "VenueSetup.DeleteLocation"}} onPress={{request: {call: delegate.renameVenue, onSuccess: ["reload"], prompt: {title: {key: "Common.Save"}, message: {key: "Common.Save"}, placeholder: {key: "Common.Save"}, button: {key: "Common.Save"}, keyboard: "number", initial: dto.addressText}}}} />'
local prompt_report, prompt_emit = check_and_emit(replace(source, CLEAR_ROW, PROMPT_REQUEST))
expect(#prompt_report.errors == 0, "a prompt request passes the checker", table.concat(prompt_report.errors, "; "))
local prompt_files = prompt_emit()
expect_has(prompt_files["UGVenueBridge.h"], "- (void)renameVenue:(NSString *)value completion:(void (^)(BOOL success))completion;", "a prompt request takes the typed text and a completion")
expect_has(prompt_files["UGVenueController.m"], 'action:^{ [weakSelf.screen promptWithTitle:UGStr_Common_Save() message:UGStr_Common_Save() placeholder:UGStr_Common_Save() keyboard:UGTableKeyboardNumber initial:content.addressText button:UGStr_Common_Save() perform:^(NSString *value) { [weakSelf.bridge renameVenue:value completion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:UGTableRequestPolicyReload failurePolicy:UGTableRequestPolicyNone errorText:nil]; }]; }]; }', "a prompt asks for the text, then finishes with its policies")
local ARGUMENT_TITLE = '<Cell title={{key: "VenueSetup.DeleteLocation", args: [{format: "text", source: dto.addressText}]}} destructive onPress={delegate.clearLocation} />'
local argument_report, argument_emit = check_and_emit(replace(source, CLEAR_ROW, ARGUMENT_TITLE))
expect(#argument_report.errors == 0, "a localized title with a text argument passes the checker", table.concat(argument_report.errors, "; "))
expect_has(argument_emit()["UGVenueController.m"], "UGStr_VenueSetup_DeleteLocation(content.addressText)", "a localized title passes its text argument to the accessor")
local DATE_ARGUMENT_TITLE = '<Cell title={{key: "VenueSetup.DeleteLocation", args: [{format: "date", source: dto.addressText}]}} destructive onPress={delegate.clearLocation} />'
local date_argument_report = check_and_emit(replace(source, CLEAR_ROW, DATE_ARGUMENT_TITLE))
expect(#date_argument_report.errors > 0, "a date argument is a checker error")

do
local mapped_text = [[
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {rows: {list: "item"}, isLoading: "bool", noticeShown: "bool", heading: "text"},
  item: {userId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {noticeShown: {bridge: "noticeShown", args: []}, heading: {bridge: "heading", args: []}},
  list: {items: "rows", model: "AcmeRecord", access: "dictionary", loading: "isLoading", imports: ["AcmeConverters.h"],
    fields: {userId: {from: "id", via: "AcmeInt64"}, title: {from: "title", via: "AcmeText"}, subtitle: {from: ["first", "second"], via: "AcmeJoin"}}},
};

export default (
  <Screen title={dto.heading} tableStyle="plain" fidelity="settings_grouped_reload">
    <Section status={{loading: {key: "Venue.Title"}, loadingWhen: dto.isLoading, failed: {key: "Venue.Title"}, failedWhen: dto.noticeShown}}>
      <FlatList data={dto.rows} keyExtractor="userId">
        <Cell title={item.title} subtitle={item.subtitle} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
]]
local mapped_report, mapped_emit = check_and_emit(mapped_text)
expect(#mapped_report.errors == 0, "a list screen passes the checker", table.concat(mapped_report.errors, "; "))
local mapped_files = mapped_emit()
local mapped_h = mapped_files["UGVenueListBridge.h"]
local mapped_m = mapped_files["UGVenueListBridge.m"]
expect(mapped_h ~= nil and mapped_m ~= nil, "a list screen gets a list bridge")
expect_has(mapped_h, "@protocol UGVenueListHandler <NSObject>", "the list bridge declares what the app supplies")
expect_has(mapped_h, "- (void)loadModelsWithCompletion:(void (^)(UGVenueModels *container, NSError *error))completion;", "the handler loads the models into a typed container")
local mapped_models_h = mapped_files["UGVenueModels.h"]
local mapped_models_m = mapped_files["UGVenueModels.m"]
expect(mapped_models_h ~= nil and mapped_models_m ~= nil, "a list screen gets a models container")
expect_has(mapped_models_h, "@property (nonatomic, copy) NSArray *models;", "the container holds the models of its list")
expect_has(mapped_models_m, "NSAssert([item isKindOfClass:[AcmeRecord class]]", "the container checks each model's class")
expect_has(mapped_h, "- (void)selectModel:(AcmeRecord *)model;", "the handler receives the selected model")
expect_has(mapped_h, "- (BOOL)noticeShown;", "a derived getter is the handler's")
expect_has(mapped_h, "@class AcmeRecord;", "the list bridge header declares the model class")
expect_has(mapped_h, "@interface UGVenueListBridge : NSObject <UGVenueBridge>", "the list bridge is the screen's bridge")
expect_has(mapped_h, "@property (nonatomic, assign) long long userId;", "the item class holds each mapped field")
expect_has(mapped_m, '#import "AcmeConverters.h"', "the list bridge imports its converters")
expect_has(mapped_m, 'item.userId = AcmeInt64(model[@"id"]);', "a dictionary field goes through its converter")
expect_has(mapped_m, 'item.subtitle = AcmeJoin(model[@"first"], model[@"second"]);', "a field can join several keys")
expect_has(mapped_m, "content.isLoading = !self.loaded;", "the loading field follows the loaded flag")
expect_has(mapped_m, "- (BOOL)noticeShown {\n\treturn [self.handler noticeShown];\n}", "a derived getter is forwarded to the handler")
expect_has(mapped_m, "[self.handler selectModel:((UGVenueListItem *)item).model];", "a selection reaches the handler with the model")
expect(not has(mapped_m, "content.loadFailed"), "a list without a failed field sets none")
expect(#check_and_emit(replace(mapped_text, 'from: "id", via: "AcmeInt64"', 'from: "id"')).errors > 0, "a dictionary field without a converter is a checker error")
expect(#check_and_emit(replace(mapped_text, ', title: {from: "title", via: "AcmeText"}', '')).errors > 0, "an item field the list does not map is a checker error")
expect(#check_and_emit(replace(mapped_text, 'derived: {noticeShown: {bridge: "noticeShown", args: []}, ', 'derived: {')).errors > 0, "a content field with no source is a checker error")
expect(#check_and_emit(replace(mapped_text, 'items: "rows"', 'items: "heading"')).errors > 0, "the items name a list field")
expect(#check_and_emit(replace(mapped_text, 'access: "dictionary"', 'access: "array"')).errors > 0, "the access is dictionary or object")
do
local dismissed_report, dismissed_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress', 'accessory="disclosure" onDismiss={{dismiss: true}} onPress'))
expect(#dismissed_report.errors == 0, "a list Cell with a model dismiss passes the checker", table.concat(dismissed_report.errors, "; "))
local dismissed_files = dismissed_emit()
expect_has(dismissed_files["UGVenueListBridge.h"], "- (void)dismissModel:(AcmeRecord *)model;", "the handler is told which model was dismissed")
expect_has(dismissed_files["UGVenueListBridge.m"], "[self.handler dismissModel:((UGVenueListItem *)item).model];", "the list bridge hands the dismissed model to the handler")
end
local chosen_text = replace(mapped_text, 'accessory="disclosure" onPress', 'accessory="checkmark" value={item.selected} onPress')
local chosen_report, chosen_emit = check_and_emit(chosen_text)
expect(#chosen_report.errors == 0, "a checkmark Cell with a subtitle passes the checker", table.concat(chosen_report.errors, "; "))
local chosen_files = chosen_emit()
expect_has(chosen_files["UGVenueListBridge.h"], "- (BOOL)isSelectedModel:(AcmeRecord *)model;", "the handler says which models are selected")
expect_has(chosen_files["UGVenueListBridge.h"], "@property (nonatomic, assign) BOOL selected;", "the list item holds the selected flag")
expect_has(chosen_files["UGVenueListBridge.m"], "item.selected = [self.handler isSelectedModel:model];", "the selected flag comes from the handler")
expect_has(chosen_files["UGVenueController.m"], "action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];", "a subtitle row is checked by the item's selected flag")
do
local checked_chat_report, checked_chat_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="avatar" chatId={item.userId} value={item.selected} onPress={{select: true}} />'))
expect(#checked_chat_report.errors == 0, "an avatar Cell with value passes the checker", table.concat(checked_chat_report.errors, "; "))
expect_has(checked_chat_emit()["UGVenueController.m"], "withImageSource:[AcmeAvatarRowImage chatAvatarWithChatId:item.userId]] checkedWhen:item.selected]", "an avatar Cell's value is its checked state")
local stray_value_report, stray_value_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} detail={item.key} value={item.selected} accessory="disclosure" onPress={{select: true}} />'))
expect(#stray_value_report.errors == 0 and refused(stray_value_emit), "a value on a disclosure Cell is refused by the emitter")
end
do
local accessory_report, accessory_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress', 'accessory="disclosure" onAccessoryPress={{accessory: true}} onPress'))
expect(#accessory_report.errors == 0, "a row accessory action passes the checker", table.concat(accessory_report.errors, "; "))
local accessory_files = accessory_emit()
expect_has(accessory_files["UGVenueController.m"], "accessoryTappedWith:^(NSIndexPath *indexPath) { [weakSelf.bridge accessoryItem:item atIndexPath:indexPath]; }]", "the row's accessory tap goes to the bridge with its index path")
expect_has(accessory_files["UGVenueBridge.h"], "- (void)accessoryItem:(id<UGVenueItem>)item atIndexPath:(NSIndexPath *)indexPath;", "the bridge protocol has the accessory tap")
expect_has(accessory_files["UGVenueListBridge.h"], "- (void)accessoryModel:(AcmeRecord *)model atIndexPath:(NSIndexPath *)indexPath;", "the handler receives the model and the index path")
expect_has(accessory_files["UGVenueListBridge.m"], "[self.handler accessoryModel:((UGVenueListItem *)item).model atIndexPath:indexPath];", "the list bridge forwards the accessory tap to the handler")
local accessory_bad_report, accessory_bad_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress', 'accessory="disclosure" onAccessoryPress={delegate.tapRow} onPress'))
expect(#accessory_bad_report.errors == 0 and refused(accessory_bad_emit), "an accessory action that is not the accessory event is refused by the emitter")
end
do
local component_report, component_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "dataWithTitle:chosen:", args: [item.title, item.selected]}} height={52} onPress={{select: true}} />'))
expect(#component_report.errors == 0, "a Component row passes the checker", table.concat(component_report.errors, "; "))
local component_files = component_emit()
expect_has(component_files["UGVenueController.m"], "[UGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@\"section1_%lld\", (long long)item.userId] height:52 data:[AcmeRowData dataWithTitle:item.title chosen:item.selected]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]", "a Component row builds its slot data with the factory and the item fields")
expect_has(component_files["UGVenueController.m"], "#import \"AcmeRowData.h\"", "the controller imports the slot data class")
local component_bad_report, component_bad_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "dataWithTitle:chosen:", args: [item.title]}} height={52} />'))
expect(#component_bad_report.errors == 0 and refused(component_bad_emit), "a Component factory with a different number of parts than args is refused by the emitter")
end
do
local sectioned_text = replace(replace(replace(replace(mapped_text,
    'content: {rows: {list: "item"}, isLoading: "bool", noticeShown: "bool", heading: "text"},', 'content: {rows: {list: "item"}, isLoading: "bool", noticeShown: "bool", heading: "text", letters: "texts"},'),
    'item: {userId: "int64", title: "text", subtitle: "text"},', 'item: {userId: "int64", title: "text", subtitle: "text", initial: "text", isFirst: "bool"},'),
    'heading: {bridge: "heading", args: []}},', 'heading: {bridge: "heading", args: []}, letters: {bridge: "letters", args: []}},'),
    'subtitle: {from: ["first", "second"], via: "AcmeJoin"}}},', 'subtitle: {from: ["first", "second"], via: "AcmeJoin"}, initial: {from: "title", via: "AcmeText"}, isFirst: {from: "first", via: "AcmeBool"}}},')
sectioned_text = replace(sectioned_text, [[<Screen title={dto.heading} tableStyle="plain" fidelity="settings_grouped_reload">
    <Section status={{loading: {key: "Venue.Title"}, loadingWhen: dto.isLoading, failed: {key: "Venue.Title"}, failedWhen: dto.noticeShown}}>
      <FlatList data={dto.rows} keyExtractor="userId">
        <Cell title={item.title} subtitle={item.subtitle} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>]], [[<Screen title={dto.heading} tableStyle="plain" fidelity="settings_grouped_reload" indexTitles={dto.letters}>
    <SectionList data={dto.rows} keyExtractor="userId" sectionExtractor="initial">
      <Cell title={item.title} subtitle={item.subtitle} accessory="disclosure" onPress={{select: true}} />
    </SectionList>
  </Screen>]])
    local sectioned_report, sectioned_emit = check_and_emit(sectioned_text)
    expect(#sectioned_report.errors == 0, "a section list passes the checker", table.concat(sectioned_report.errors, "; "))
    local sectioned_files = sectioned_emit()
    expect_has(sectioned_files["UGVenueController.m"], "if (listSection == nil || ![item.initial isEqualToString:listTitle]) {", "a section list starts a section when the section field changes")
    expect_has(sectioned_files["UGVenueController.m"], "listSection = [UGTableSection sectionWithIdentifier:listTitle header:(listTitle.length > 0 ? listTitle : nil) footer:nil];", "a section list titles its sections by the section field")
    expect_has(sectioned_files["UGVenueController.m"], "screen.sectionIndexTitles = letters;", "the index titles come from the derived texts field")
    expect_has(sectioned_files["UGVenueBridge.h"], "- (NSArray *)letters;", "a derived texts field is an array from the bridge")
    local slotted_report, slotted_emit = check_and_emit(replace(sectioned_text, 'sectionExtractor="initial">', 'sectionExtractor="initial" headerSlot={{type: "AcmeDividerData", factory: "dataWithTitle:first:", args: [item.initial, item.isFirst], height: 28}}>'))
    expect(#slotted_report.errors == 0, "a section list header slot passes the checker", table.concat(slotted_report.errors, "; "))
    local slotted_controller = slotted_emit()["UGVenueController.m"]
    expect_has(slotted_controller, "listSection = [UGTableSection sectionWithIdentifier:listTitle header:nil footer:nil];\n\t        if (listTitle.length > 0) {\n\t            listSection.headerSlotData = [AcmeDividerData dataWithTitle:item.initial first:item.isFirst];\n\t            listSection.headerSlotHeight = 28;\n\t        }", "a section list builds a header slot from the first item of each section")
    local bad_extractor_report = check_and_emit(replace(sectioned_text, 'sectionExtractor="initial"', 'sectionExtractor="userId"'))
    expect(#bad_extractor_report.errors > 0, "a section extractor that is not a text item field is a checker error")
    local busy_report, busy_emit = check_and_emit(replace(sectioned_text, 'title={item.title} subtitle={item.subtitle} accessory="disclosure" onPress={{select: true}} />', 'title={item.title} accessory="disclosure" busy={dto.isLoading} onPress={{select: true}} />'))
    expect(#busy_report.errors == 0, "a disclosure Cell with busy passes the checker", table.concat(busy_report.errors, "; "))
    expect_has(busy_emit()["UGVenueController.m"], "busyWhen:content.isLoading]", "a disclosure row shows a spinner while busy")
    local paged_report, paged_emit =check_and_emit(replace(sectioned_text, 'sectionExtractor="initial">', 'sectionExtractor="initial" hasMore={dto.isLoading} onLoadMore={delegate.loadNextPage}>'))
    expect(#paged_report.errors == 0, "a section list with hasMore and onLoadMore passes the checker", table.concat(paged_report.errors, "; "))
    local paged_controller = paged_emit()["UGVenueController.m"]
    expect_has(paged_controller, "if (listSection != nil) {\n\t    listSection.hasMore = content.isLoading;\n\t    listSection.loadMoreAction = ^{ [weakSelf.bridge loadNextPage]; };\n\t}", "a section list pages through its last section")
end
do
local style_text = replace(replace(replace(mapped_text, 'heading: "text"', 'heading: "text", wide: "bool"'), 'derived: {', 'derived: {wide: {bridge: "isWide", args: []}, '),
    'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" plainWhen={dto.wide} rightItem={{title: {key: "Venue.Title"}, onPress: {dismiss: true}, bold: dto.wide}}>')
local style_report, style_emit = check_and_emit(style_text)
expect(#style_report.errors == 0, "plainWhen and a bold binding pass the checker", table.concat(style_report.errors, "; "))
local style_files = style_emit()
expect_has(style_files["UGVenueController.m"], "style:(bridge != nil && [bridge isWide]) ? UGTableStylePlain : UGTableStyle", "the table style follows the bridge getter at init")
expect_has(style_files["UGVenueController.m"], "rightBarItem.bold = wide;", "a bar item takes bold from a bool binding")
local empty_report, empty_emit = check_and_emit(replace(style_text, 'plainWhen={dto.wide}', 'emptyState={{title: dto.heading, text: {key: "Venue.Title"}}}'))
expect(#empty_report.errors == 0, "an empty state passes the checker", table.concat(empty_report.errors, "; "))
expect_has(empty_emit()["UGVenueController.m"], "screen.emptyTitle = heading;", "an empty state takes its title from a text field")
local style_bad_report = check_and_emit(replace(style_text, 'plainWhen={dto.wide}', 'plainWhen={dto.heading}'))
expect(#style_bad_report.errors > 0, "plainWhen that is not a bool field is refused")
end
do
local tall_text = replace(replace(replace(mapped_text, 'heading: "text"', 'heading: "text", tall: "int", gap: "int"'), 'derived: {', 'derived: {tall: {bridge: "headerHeight", args: []}, gap: {bridge: "gapHeight", args: []}, '),
    'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" tableHeader={{type: "AcmeHeaderData", factory: "dataWithTitle:", args: [dto.heading], height: dto.tall}}>')
tall_text = replace(tall_text, '<Section status=', '<Section untitledHeader={dto.gap} untitledFooter={dto.gap} status=')
local tall_report, tall_emit = check_and_emit(tall_text)
expect(#tall_report.errors == 0, "heights from a bridge number pass the checker", table.concat(tall_report.errors, "; "))
local tall_controller = tall_emit()["UGVenueController.m"]
expect_has(tall_controller, "screen.tableHeaderSlotHeight = (CGFloat)tall;", "a table header height can be a bridge number")
expect_has(tall_controller, "overrideUntitledHeaderHeight:(CGFloat)gap];", "an untitled header height can be a bridge number")
expect_has(tall_controller, "overrideUntitledFooterHeight:(CGFloat)gap];", "an untitled footer height can be a bridge number")
end
do
local photo_text =replace(replace(replace(mapped_text, 'heading: "text"', 'heading: "text", photo: "object"'), 'derived: {', 'derived: {photo: {bridge: "headerPhoto", args: []}, '),
    'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" tableHeader={{type: "AcmeHeaderData", factory: "dataWithTitle:photo:", args: [dto.heading, dto.photo], height: 76}}>')
local photo_report, photo_emit = check_and_emit(photo_text)
expect(#photo_report.errors == 0, "a derived object field (a photo for a header slot) passes the checker", table.concat(photo_report.errors, "; "))
local photo_files = photo_emit()
expect_has(photo_files["UGVenueBridge.h"], "- (id)headerPhoto;", "a derived object field is a bridge method returning id")
local image_report, image_emit = check_and_emit(replace(photo_text, 'tableHeader={{type: "AcmeHeaderData", factory: "dataWithTitle:photo:", args: [dto.heading, dto.photo], height: 76}}', 'emptyState={{title: dto.heading, image: dto.photo}}'))
expect(#image_report.errors == 0, "an empty state with an image passes the checker", table.concat(image_report.errors, "; "))
expect_has(image_emit()["UGVenueController.m"], "screen.emptyImage = (UIImage *)photo;", "an empty state takes its image from an object field")
expect_has(photo_files["UGVenueController.m"], "[AcmeHeaderData dataWithTitle:heading photo:photo]", "the derived object reaches the header slot data")
local slot_text = replace(replace(mapped_text, 'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" tableHeader={{type: "AcmeHeaderData", factory: "dataWithTitle:", args: [dto.heading], height: 76}}>'),
    '<Section status=', '<Section headerSlot={{type: "AcmeSectionData", factory: "dataWithCount:flag:", args: [3, true], height: 40}} status=')
local slot_report, slot_emit = check_and_emit(slot_text)
expect(#slot_report.errors == 0, "header slots pass the checker", table.concat(slot_report.errors, "; "))
local slot_controller = slot_emit()["UGVenueController.m"]
expect_has(slot_controller, "screen.tableHeaderSlotData = [AcmeHeaderData dataWithTitle:heading];\n\tscreen.tableHeaderSlotHeight = 76;", "a table header is slot data with a height")
expect_has(slot_controller, "section1.headerSlotData = [AcmeSectionData dataWithCount:3 flag:YES];\n\tsection1.headerSlotHeight = 40;", "a section header slot is slot data with a height")
expect_has(slot_controller, "#import \"AcmeHeaderData.h\"", "the slot data class is imported")
local footer_slot_text = replace(mapped_text, 'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" tableFooter={{type: "AcmeFooterData", factory: "dataWithTitle:", args: [dto.heading], height: 44}}>')
local footer_slot_report, footer_slot_emit = check_and_emit(footer_slot_text)
expect(#footer_slot_report.errors == 0, "a table footer slot passes the checker", table.concat(footer_slot_report.errors, "; "))
local footer_slot_controller = footer_slot_emit()["UGVenueController.m"]
expect_has(footer_slot_controller, "screen.tableFooterSlotData = [AcmeFooterData dataWithTitle:heading];\n\tscreen.tableFooterSlotHeight = 44;", "a table footer is slot data with a height")
local footer_both_report, footer_both_emit = check_and_emit(replace(footer_slot_text, 'fidelity="settings_grouped_reload"', 'fidelity="settings_grouped_reload" footerHeight={20}'))
expect(#footer_both_report.errors == 0 and refused(footer_both_emit), "a table footer and a footer height are refused together")
local slot_bad_report, slot_bad_emit = check_and_emit(replace(slot_text, ', height: 76', ''))
expect(#slot_bad_report.errors == 0 and refused(slot_bad_emit), "a header slot without a height is refused by the emitter")
end
do
local row_report, row_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'detailTone="accent" trailing={item.subtitle} removeTitle={{key: "Venue.Title"}} removable={dto.noticeShown} onRemove={{remove: true}} onPress={{select: true}} />'))
expect(#row_report.errors == 0, "a row with detail tone, trailing text and a removal passes the checker", table.concat(row_report.errors, "; "))
local row_files = row_emit()
expect_has(row_files["UGVenueController.m"], "withDetailTone:UGTableRowToneAccent]", "a detail tone is set on the row")
expect_has(row_files["UGVenueController.m"], "withTrailingText:item.subtitle]", "a trailing text is set on the row")
expect_has(row_files["UGVenueController.m"], "removableWhen:noticeShown title:", "a removal is conditional on its item field")
expect_has(row_files["UGVenueController.m"], "action:^{ [weakSelf.bridge removeItem:item]; }]", "a row removal goes to the bridge")
expect_has(row_files["UGVenueListBridge.h"], "- (void)removeModel:(AcmeRecord *)model;", "the handler removes a model")
local row_bad_report, row_bad_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'accessory="disclosure" removeTitle={{key: "Venue.Title"}} onPress={{select: true}} />'))
expect(#row_bad_report.errors == 0 and refused(row_bad_emit), "a removeTitle without onRemove is refused by the emitter")
end
do
local tone_report, tone_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'titleStyle="bold14" detailStyle="default" detailLines={1} tone="muted" />'))
expect(#tone_report.errors == 0, "a muted bold14 title passes the checker", table.concat(tone_report.errors, "; "))
expect_has(tone_emit()["UGVenueController.m"], "styledWithTitleStyle:UGTableTextStyleBold14 detailStyle:UGTableTextStyleDefault detailLines:1 disclosed:NO] withTitleTone:UGTableRowToneMuted]", "a subtitle row takes its title tone after its styles")
local tone_link_report, tone_link_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'accessory="link" tone="muted" onPress={{select: true}} />'))
expect(#tone_link_report.errors == 0, "a link Cell passes the checker with a tone", table.concat(tone_link_report.errors, "; "))
expect_has(tone_link_emit()["UGVenueController.m"], "tone:UGTableRowToneMuted", "a link Cell takes its tone")
local centred_report, centred_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'accessory="link" align="center" onPress={{select: true}} />'))
expect(#centred_report.errors == 0, "a centred link Cell passes the checker", table.concat(centred_report.errors, "; "))
expect_has(centred_emit()["UGVenueController.m"], "] centred]", "a link Cell takes a centred title")
local align_word_report, align_word_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'accessory="link" align="left" onPress={{select: true}} />'))
expect(#align_word_report.errors > 0 or refused(align_word_emit), "an align other than center is refused")
local align_disclosure_report, align_disclosure_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'accessory="disclosure" align="center" onPress={{select: true}} />'))
expect(#align_disclosure_report.errors == 0 and refused(align_disclosure_emit), "align on a Cell that is not a link is refused by the emitter")
local trailing_bad_report, trailing_bad_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'accessory="switch" value={item.selected} trailing={item.title} onValueChange={{toggle: true}} />'))
expect(#trailing_bad_report.errors == 0 and refused(trailing_bad_emit), "trailing text on a switch Cell is refused by the emitter")
local tone_word_report, tone_word_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress={{select: true}} />', 'titleStyle="bold14" tone="purple" />'))
expect(#tone_word_report.errors > 0 or refused(tone_word_emit), "an unknown tone is refused")
end
do
local press_report, press_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress', 'accessory="disclosure" onLongPress={{longPress: true}} onPress'))
expect(#press_report.errors == 0, "a row long press passes the checker", table.concat(press_report.errors, "; "))
local press_files = press_emit()
expect_has(press_files["UGVenueController.m"], "longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]", "a row long press goes to the bridge")
expect_has(press_files["UGVenueBridge.h"], "- (void)longPressItem:(id<UGVenueItem>)item;", "the bridge protocol has the long press")
expect_has(press_files["UGVenueListBridge.h"], "- (void)longPressModel:(AcmeRecord *)model;", "the handler receives the model")
expect_has(press_files["UGVenueListBridge.m"], "[self.handler longPressModel:((UGVenueListItem *)item).model];", "the list bridge forwards the long press")
do
local single_text_report, single_text_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<TextInput value={item.title} onChangeText={{change: true}} onFocus={{focus: true}} marked={item.selected} onMark={{mark: true}} />'))
expect(#single_text_report.errors == 0, "an editable row of a single list passes the checker", table.concat(single_text_report.errors, "; "))
local single_text_files = single_text_emit()
expect_has(single_text_files["UGVenueListBridge.h"], "- (void)changeModel:(AcmeRecord *)model text:(NSString *)text;", "the handler of a single list receives the text")
expect_has(single_text_files["UGVenueListBridge.h"], "- (void)focusModel:(AcmeRecord *)model;", "the handler of a single list receives the focus")
expect_has(single_text_files["UGVenueListBridge.m"], "[self.handler markModel:((UGVenueListItem *)item).model];", "the list bridge forwards the marker tap")
end
local component_press_report, component_press_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "dataWithTitle:", args: [item.title]}} height={52} onPress={{select: true}} onLongPress={{longPress: true}} />'))
expect(#component_press_report.errors == 0, "a Component long press passes the checker", table.concat(component_press_report.errors, "; "))
expect_has(component_press_emit()["UGVenueController.m"], "tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]", "a Component row takes a long press after its tap")
do
local comp_enabled_report, comp_enabled_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "dataWithTitle:", args: [item.title]}} height={52} enabled={item.selected} onPress={{select: true}} />'))
expect(#comp_enabled_report.errors == 0, "a Component enabled by an item bool passes the checker", table.concat(comp_enabled_report.errors, "; "))
expect_has(comp_enabled_emit()["UGVenueController.m"], "tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] enabledWhen:item.selected]", "a Component row can be disabled by an item bool")
local display_report, display_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "dataWithTitle:", args: [item.title]}} height={52} onDisplay={{display: true}} onEndDisplay={{endDisplay: true}} />'))
expect(#display_report.errors == 0, "a Component display and end display pass the checker", table.concat(display_report.errors, "; "))
local display_files = display_emit()
expect_has(display_files["UGVenueController.m"], "displayedWith:^{ [weakSelf.bridge displayItem:item]; }] endDisplayedWith:^{ [weakSelf.bridge endDisplayItem:item]; }]", "a Component row takes display and end display blocks")
expect_has(display_files["UGVenueListBridge.h"], "- (void)displayModel:(AcmeRecord *)model;", "the handler receives the displayed model")
expect_has(display_files["UGVenueListBridge.h"], "- (void)endDisplayModel:(AcmeRecord *)model;", "the handler receives the model that left the screen")
expect_has(display_files["UGVenueListBridge.m"], "[self.handler endDisplayModel:((UGVenueListItem *)item).model];", "the list bridge forwards the end of display")
local remove_component_report, remove_component_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "dataWithTitle:", args: [item.title]}} height={52} removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} removable={item.selected} />'))
expect(#remove_component_report.errors == 0, "a Component row with removal passes the checker", table.concat(remove_component_report.errors, "; "))
local remove_component_files = remove_component_emit()
expect_has(remove_component_files["UGVenueController.m"], "removableWhen:item.selected title:UGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]", "a Component row is removable under its condition")
expect_has(remove_component_files["UGVenueListBridge.h"], "- (void)removeModel:(AcmeRecord *)model;", "the handler receives the removed model")
local bare_report, bare_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "plainData", args: []}} height={44} />'))
expect(#bare_report.errors == 0, "a Component with a factory that takes nothing passes the checker", table.concat(bare_report.errors, "; "))
expect_has(bare_emit()["UGVenueController.m"], "data:[AcmeRowData plainData]]", "a factory with no arguments is called bare")
end
do
local rich_text = [[
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {body: "object", heading: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.heading} tableStyle="grouped" fidelity="settings_grouped_reload">
    <Section richFooter={dto.body} onFooterLink={delegate.openLink}>
      <Cell title={{key: "Venue.Title"}} onPress={delegate.decline} />
    </Section>
  </Screen>
);
]]
local rich_report, rich_emit = check_and_emit(rich_text)
expect(#rich_report.errors == 0, "a section with a rich footer passes the checker", table.concat(rich_report.errors, "; "))
local rich_files = rich_emit()
expect_has(rich_files["UGVenueController.m"], "section1.richFooter = content.body;\n\tsection1.richFooterLink = ^(NSDictionary *link) { [weakSelf.bridge openLink:link]; };", "a rich footer sets the attributed text and the link handler")
expect_has(rich_files["UGVenueBridge.h"], "- (void)openLink:(NSDictionary *)value;", "the link delegate takes the link dictionary")
local rich_alone_report, rich_alone_emit = check_and_emit(replace(rich_text, ' onFooterLink={delegate.openLink}', ''))
expect(#rich_alone_report.errors == 0 and refused(rich_alone_emit), "a rich footer without onFooterLink is refused by the emitter")
local rich_both_report, rich_both_emit = check_and_emit(replace(rich_text, '<Section richFooter', '<Section footer={dto.heading} richFooter'))
expect(#rich_both_report.errors == 0 and refused(rich_both_emit), "a footer and a rich footer together are refused by the emitter")
local rich_text_report, rich_text_emit = check_and_emit(replace(rich_text, 'body: "object"', 'body: "text"'))
expect(#rich_text_report.errors == 0 and refused(rich_text_emit), "a rich footer bound to a text field is refused by the emitter")
end
do
local pack_text = [[
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput, SearchBar } from "uigen";

export const contract: ScreenContract = {
  content: {heading: "text", minAge: "int", stamp: "int64", busy: "bool", on: "bool", flag: "bool", pairs: "text", name: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.heading} tableStyle="grouped" fidelity="settings_grouped_reload" rightItem={{busy: dto.busy}}>
    <SearchBar placeholder={{key: "Venue.Title"}} onChangeText={delegate.find} status={dto.heading} when={dto.flag} />
    <Section footerPositive={dto.on} footerNegative={dto.flag} footer={{key: "Venue.Title", args: [{format: "count", source: dto.minAge}, {format: "date", source: dto.stamp, missing: {key: "Venue.Title"}}]}}>
      <Cell title={{key: "Venue.Title"}} accessory="switch" value={dto.on} detail={dto.pairs} enabled={dto.flag} titleLines={0} titleStyle="bold17" id="venue.switch" onValueChange={delegate.flip} onPress={delegate.open} />
      <Cell title={{key: "Venue.Title"}} accessory="link" tone="normal" detail={dto.pairs} enabled={dto.flag} hiddenWhen={dto.isEditing} onPress={delegate.open} />
      <TextInput value={dto.name} placeholder={{key: "Venue.Title"}} onChangeText={delegate.rename} multiline={true} sanitize="username" prefix={{key: "Venue.Title"}} debounce={0.5} onDebounce={delegate.check} />
    </Section>
  </Screen>
);
]]
local pack_report, pack_emit = check_and_emit(pack_text)
expect(#pack_report.errors == 0, "the batch five grammar passes the checker", table.concat(pack_report.errors, "; "))
local pack_files = pack_emit()
local pack_controller = pack_files["UGVenueController.m"]
expect_has(pack_controller, "UGStr_Venue_Title((long)content.minAge, UGTableFormatDate((long long)content.stamp, UGStr_Venue_Title()))", "a count and a date argument format in the text")
expect_has(pack_controller, "#import \"UGTableFormat.h\"", "a date argument imports the format helpers")
expect_has(pack_controller, "UGTableBarItem *rightBarItem = [UGTableBarItem barItem];\n\trightBarItem.busy = content.busy;", "a bar item with only busy is a spinner")
expect_has(pack_controller, "withDetail:content.pairs] tappedWith:^{ [weakSelf.bridge open]; [weakSelf refreshScreen]; }] enabledWhen:content.flag] wrappingTitleToLines:0]", "a switch Cell takes detail, a tap and enabled, and titleLines 0")
expect_has(pack_controller, "linkRowWithIdentifier:@\"section1_row2\" title:UGStr_Venue_Title() tone:UGTableRowToneNormal", "a link Cell takes a tone")
expect_has(pack_controller, "if (!(self.isEditing)) [section1 addRow:", "a Cell is hidden while the table is editing, from the generated edit state")
expect_has(pack_controller, "sanitizedWith:UGTableTextSanitizerUsername] prefixedWith:UGStr_Venue_Title()] debouncedWithDelay:0.5 action:", "a text input sanitizes, prefixes and debounces")
expect_has(pack_controller, "] multiline", "a text input can take several lines")
local multiline_bad_report, multiline_bad_emit = check_and_emit(replace(pack_text, 'multiline={true}', 'multiline={false}'))
expect(#multiline_bad_report.errors == 0 and refused(multiline_bad_emit), "a multiline text input that is not true is refused by the emitter")
expect_has(pack_controller, "section1.footerPositive = content.on;", "a section footer can be positive")
expect_has(pack_controller, "section1.footerNegative = content.flag;", "a section footer can be negative, as a form error")
expect_has(pack_controller, "screen.searchStatus = content.heading;", "a search bar can show a status text")
expect_has(pack_controller, "screen.searchHidden = !(content.flag);", "a search bar can be hidden by a bool field")
expect_has(pack_controller, "styledWithTitleStyle:UGTableTextStyleBold17", "a switch Cell takes a title style")
expect_has(pack_controller, "changed:^(BOOL on) { [weakSelf.bridge flip:on]; }]", "a switch does not refresh the screen after its handler")
expect_has(pack_controller, "RowWithIdentifier:@\"venue.switch\"", "a row can name its own identifier")
local id_twice_report, id_twice_emit = check_and_emit(replace(pack_text, '<Cell title={{key: "Venue.Title"}} accessory="link" tone="normal"', '<Cell id="venue.switch" title={{key: "Venue.Title"}} accessory="link" tone="normal"'))
expect(#id_twice_report.errors == 0 and refused(id_twice_emit), "two rows with one id are refused")
local bar_title_only_report, bar_title_only_emit = check_and_emit(replace(pack_text, 'rightItem={{busy: dto.busy}}', 'rightItem={{title: {key: "Venue.Title"}}}'))
expect(#bar_title_only_report.errors == 0 and refused(bar_title_only_emit), "a bar item with a title and no tap is refused by the emitter")
local date_bad_report, date_bad_emit = check_and_emit(replace(pack_text, ', missing: {key: "Venue.Title"}', ''))
expect(#date_bad_report.errors > 0, "a date argument without missing is a checker error")
local count_bad_report = check_and_emit(replace(pack_text, 'source: dto.minAge', 'source: dto.heading'))
expect(#count_bad_report.errors > 0, "a count argument over a text field is a checker error")
end
do
local change_report, change_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "dataWithMinute:changed:", args: [item.userId]}} height={52} onChange={{change: true}} />'))
expect(#change_report.errors == 0, "a Component change event passes the checker", table.concat(change_report.errors, "; "))
local change_files = change_emit()
expect_has(change_files["UGVenueController.m"], "[AcmeRowData dataWithMinute:item.userId changed:^(NSInteger value) { [weakSelf.bridge changeItem:item value:value]; }]", "a Component passes its change block to the factory")
expect_has(change_files["UGVenueListBridge.h"], "- (void)changeModel:(AcmeRecord *)model value:(NSInteger)value;", "the handler receives the changed model and value")
local image_report, image_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Cell title={item.title} subtitle={item.subtitle} image={item.title} onPress={{select: true}} />'))
expect(#image_report.errors == 0, "an image Cell passes the checker", table.concat(image_report.errors, "; "))
expect_has(image_emit()["UGVenueController.m"], "imageRowWithIdentifier:", "an image Cell is an image row")
local image_check_report, image_check_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Cell title={item.title} subtitle={item.subtitle} image={item.title} titleStyle="regular28" accessory="checkmark" value={item.selected} onPress={{select: true}} />'))
expect(#image_check_report.errors == 0, "an image Cell with a checkmark passes the checker", table.concat(image_check_report.errors, "; "))
expect_has(image_check_emit()["UGVenueController.m"], "image:item.title action:", "a checkmark image Cell keeps its image")
expect_has(image_check_emit()["UGVenueController.m"], "checkedWhen:item.selected", "a checkmark image Cell is checked by its value")
expect_has(image_check_emit()["UGVenueController.m"], "styledWithTitleStyle:UGTableTextStyleRegular28", "an image Cell takes a title style")
end
do
local choice_text = [[
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {ttl: "int", open: "bool", flag: "bool", note: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <Section id="timers" header={{key: "Venue.Title"}}>
      <Cell id="timers.ttl" title={{key: "Venue.Title"}} accessory="choice" current={dto.ttl} options={[{title: {key: "Venue.Title"}, value: 0}, {title: {key: "Venue.Title"}, value: 86400}]} onChoose={delegate.chooseTtl} />
      <Cell id="timers.loading" title={{key: "Venue.Title"}} accessory="choice" current={dto.ttl} detail={dto.note} enabled={dto.flag} sheetTitle={{key: "Venue.Title"}} options={[{title: {key: "Venue.Title"}, value: 0}]} onChoose={delegate.chooseTtl} />
      <Cell title={{key: "Venue.Title"}} accessory="disclosure" enabled={dto.flag} onPress={delegate.open} />
    </Section>
  </Screen>
);
]]
local choice_report, choice_emit = check_and_emit(choice_text)
expect(#choice_report.errors == 0, "a choice Cell passes the checker", table.concat(choice_report.errors, "; "))
local choice_controller = choice_emit()["UGVenueController.m"] or ""
expect_has(choice_controller, "choiceRowWithIdentifier:@\"timers.ttl\" title:UGStr_Venue_Title() current:(NSInteger)content.ttl options:@[ [UGTableOption optionWithTitle:UGStr_Venue_Title() value:0], [UGTableOption optionWithTitle:UGStr_Venue_Title() value:86400] ] choose:^(NSInteger value) { [weakSelf.bridge chooseTtl:value]; }]", "a choice Cell is a choice row with its options and handler")
expect_has(choice_controller, "choose:^(NSInteger value) { [weakSelf.bridge chooseTtl:value]; }] withDetail:content.note] withChoiceTitle:UGStr_Venue_Title()] enabledWhen:content.flag]", "a choice Cell takes a detail, its own sheet title and can be disabled by a bool field (a loading state)")
expect_has(choice_controller, "#import \"UGTableOption.h\"", "a choice Cell imports the option type")
expect_has(choice_controller, "sectionWithIdentifier:@\"timers\"", "a section can name its identifier")
expect_has(choice_controller, "disclosureRowWithIdentifier:@\"timers_row3\"", "rows of a named section are numbered under its name")
expect_has(choice_controller, "enabledWhen:content.flag]", "a disclosure Cell can be disabled by a bool field")
local no_options_report, no_options_emit = check_and_emit(replace(choice_text, ' options={[{title: {key: "Venue.Title"}, value: 0}, {title: {key: "Venue.Title"}, value: 86400}]}', ''))
expect(#no_options_report.errors == 0 and refused(no_options_emit), "a choice Cell without options is refused by the emitter")
end
do
local display_bad_report, display_bad_emit = check_and_emit(replace(chosen_text, '<Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />', '<Component data={{type: "AcmeRowData", factory: "dataWithTitle:", args: [item.title]}} height={52} onDisplay={delegate.shown} />'))
expect(#display_bad_report.errors == 0 and refused(display_bad_emit), "a display that is not the display event is refused by the emitter")
end
local press_bad_report, press_bad_emit =check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress', 'accessory="disclosure" onLongPress={delegate.hold} onPress'))
expect(#press_bad_report.errors == 0 and refused(press_bad_emit), "a long press that is not the long press event is refused by the emitter")
end
do
local reorder_text = replace(replace(mapped_text, 'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" editable={true} editableLeft={true} closesWithDone={true}>'), '<Section status=', '<Section onReorder={delegate.moveRow} status=')
local reorder_report, reorder_emit = check_and_emit(reorder_text)
expect(#reorder_report.errors == 0, "a reorderable section passes the checker", table.concat(reorder_report.errors, "; "))
local reorder_files = reorder_emit()
expect_has(reorder_files["UGVenueController.m"], "section1.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge moveRow:from to:to]; };", "a reorder goes to the bridge with both indexes")
expect_has(reorder_files["UGVenueController.m"], "screen.editable = YES;", "the screen is editable")
expect_has(reorder_files["UGVenueController.m"], "screen.editableLeft = YES;", "the screen is editable on the left")
expect_has(reorder_files["UGVenueController.m"], "screen.closesWithDone = YES;", "the screen closes with done")
expect_has(reorder_files["UGVenueBridge.h"], "- (void)moveRow:(NSInteger)from to:(NSInteger)to;", "the bridge protocol has the move")
expect_has(reorder_files["UGVenueListBridge.m"], "[self.handler moveRow:from to:to];", "the list bridge forwards the move to the handler")
local reorder_bad_report, reorder_bad_emit = check_and_emit(replace(reorder_text, 'editable={true}', 'editable={false}'))
expect(#reorder_bad_report.errors == 0 and refused(reorder_bad_emit), "editable false is refused by the emitter")
local edit_enabled_text = replace(replace(mapped_text, 'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" editable={true} editableEnabled={dto.isLoading}>')
local edit_enabled_report, edit_enabled_emit = check_and_emit(edit_enabled_text)
expect(#edit_enabled_report.errors == 0, "an Edit button enabled by a bool field passes the checker", table.concat(edit_enabled_report.errors, "; "))
expect_has(edit_enabled_emit()["UGVenueController.m"], "screen.editableDisabled = !(content.isLoading);", "the Edit button is disabled while the bool field is false")
local edit_alone_report, edit_alone_emit = check_and_emit(replace(mapped_text, 'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" editableEnabled={dto.isLoading}>'))
expect(#edit_alone_report.errors == 0 and refused(edit_alone_emit), "editableEnabled without editable is refused by the emitter")
end
do
local button_text = replace(mapped_text, 'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" bottomButton={{title: {key: "Venue.Title"}, onPress: delegate.finish, enabled: dto.noticeShown, visible: dto.isLoading, destructive: true}}>')
local button_report, button_emit = check_and_emit(button_text)
expect(#button_report.errors == 0, "a bottom button passes the checker", table.concat(button_report.errors, "; "))
local button_controller = button_emit()["UGVenueController.m"]
expect_has(button_controller, "screen.bottomButtonAction = ^{ [weakSelf.bridge finish]; [weakSelf refreshScreen]; };", "the bottom button action goes to the bridge")
expect_has(button_controller, "screen.bottomButtonEnabled = noticeShown;", "the bottom button is enabled by its field")
expect_has(button_controller, "screen.bottomButtonHidden = !content.isLoading;", "the bottom button is hidden when its visible field is false")
expect_has(button_controller, "screen.bottomButtonDestructive = YES;", "a destructive bottom button is marked")
local button_bad_report, button_bad_emit = check_and_emit(replace(button_text, ', destructive: true', ', tint: true'))
expect(#button_bad_report.errors == 0 and refused(button_bad_emit), "a bottom button with an unknown key is refused by the emitter")
local button_confirm_text = replace(button_text, 'onPress: delegate.finish', 'onPress: {request: {call: delegate.finish, confirm: {message: {key: "Venue.Title"}, button: {key: "Venue.Title"}}}}')
local button_confirm_report, button_confirm_emit = check_and_emit(button_confirm_text)
expect(#button_confirm_report.errors == 0 and refused_with(button_confirm_emit, "confirm supports row actions only"), "a confirm on a bottom button is refused with the row-only message")
local bar_confirm_text = replace(mapped_text, 'onPress: actions.save, enabled: dto.canSave', 'onPress: {request: {call: delegate.finish, confirm: {message: {key: "Venue.Title"}, button: {key: "Venue.Title"}}}}, enabled: dto.canSave')
local bar_confirm_report, bar_confirm_emit = check_and_emit(bar_confirm_text)
expect(#bar_confirm_report.errors == 0 and refused_with(bar_confirm_emit, "confirm supports row actions only"), "a confirm on a right bar item is refused with the row-only message")
local submit_report, submit_emit = check_and_emit(replace(mapped_text, '    <Section status=', '    <SearchBar onChangeText={delegate.query} onSubmit={delegate.submitQuery} />\n    <Section status='))
expect(#submit_report.errors == 0, "a search with onSubmit passes the checker", table.concat(submit_report.errors, "; "))
expect_has(submit_emit()["UGVenueController.m"], "screen.searchSubmitted = ^{ [weakSelf.bridge submitQuery]; [weakSelf refreshScreen]; };", "the search submit goes to the bridge")
end
do
local refresh_report, refresh_emit = check_and_emit(replace(mapped_text, 'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" onRefresh={delegate.reloadAll}>'))
expect(#refresh_report.errors == 0, "a Screen with onRefresh passes the checker", table.concat(refresh_report.errors, "; "))
local refresh_files = refresh_emit()
expect_has(refresh_files["UGVenueController.m"], "screen.refreshAction = ^{ [weakSelf.bridge reloadAll]; [weakSelf refreshScreen]; };", "pull to refresh calls the bridge")
expect_has(refresh_files["UGVenueBridge.h"], "- (void)reloadAll;", "the bridge protocol has the refresh method")
end
do
local editing_report, editing_emit = check_and_emit(replace(mapped_text, 'fidelity="settings_grouped_reload">', 'fidelity="settings_grouped_reload" onEditingEnd={delegate.editingDone}>'))
expect(#editing_report.errors == 0, "a Screen with onEditingEnd passes the checker", table.concat(editing_report.errors, "; "))
local editing_files = editing_emit()
expect_has(editing_files["UGVenueController.m"], "screen.editingEnded = ^{ [weakSelf.bridge editingDone]; };", "leaving edit mode calls the bridge")
local busy_report, busy_emit = check_and_emit(replace(replace(list_text, 'content: {rows: {list: "item"}},', 'content: {rows: {list: "item"}, saving: "bool"},'), bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" busy={dto.saving}>'))
expect(#busy_report.errors == 0, "a Screen with a busy binding passes the checker", table.concat(busy_report.errors, "; "))
expect_has(busy_emit()["UGVenueController.m"], "screen.busy = content.saving;", "a busy binding is read from the contract")
local footer_bound_report, footer_bound_emit = check_and_emit(replace(replace(list_text, 'content: {rows: {list: "item"}},', 'content: {rows: {list: "item"}, error: "text"},'), "<Section>", "<Section footer={dto.error}>"))
expect(#footer_bound_report.errors == 0, "a section footer bound to a field passes the checker", table.concat(footer_bound_report.errors, "; "))
local footer_bound_controller = footer_bound_emit()["UGVenueController.m"]
expect(has(footer_bound_controller, "footer:") and has(footer_bound_controller, "content.error"), "a section footer bound to a field reads that field when the screen is built")
end
do
local wrapped_report, wrapped_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress', 'accessory="disclosure" titleLines={2} onPress'))
expect(#wrapped_report.errors == 0, "a subtitle Cell with titleLines passes the checker", table.concat(wrapped_report.errors, "; "))
expect_has(wrapped_emit()["UGVenueController.m"], "disclosed:YES] wrappingTitleToLines:2]", "a subtitle row wraps its title to the given lines")
local wrapped_bad_report, wrapped_bad_emit = check_and_emit(replace(mapped_text, 'accessory="disclosure" onPress', 'accessory="disclosure" titleLines={4} onPress'))
expect(#wrapped_bad_report.errors == 0 and refused(wrapped_bad_emit), "titleLines above the limit is refused by the emitter")
end
local toggle_text = replace(replace(mapped_text, 'load: {bridge: "loadWithCompletion"},', 'load: {bridge: "loadWithCompletion"},\n  save: {bridge: "commit", args: [], success: {pop: true}, failure: {toast: {key: "Venue.Title"}}},'), 'subtitle={item.subtitle} accessory="disclosure" onPress={{select: true}}', 'accessory="switch" value={item.selected} onValueChange={{toggle: true}}')
local toggle_report, toggle_emit = check_and_emit(toggle_text)
expect(#toggle_report.errors == 0, "a switch Cell toggles its item", table.concat(toggle_report.errors, "; "))
local toggle_files = toggle_emit()
expect_has(toggle_files["UGVenueListBridge.h"], "- (void)commit:(void (^)(NSError *error))completion;", "a list screen's save is the handler's")
expect_has(toggle_files["UGVenueBridge.h"], "- (void)toggleItem:(id<UGVenueItem>)item on:(BOOL)on;", "the bridge toggles an item")
expect_has(toggle_files["UGVenueListBridge.h"], "- (void)setModel:(AcmeRecord *)model on:(BOOL)on;", "the handler receives the model and the new state")
expect_has(toggle_files["UGVenueListBridge.m"], "[self.handler setModel:((UGVenueListItem *)item).model on:on];", "the list bridge routes a toggle to the handler")
expect_has(toggle_files["UGVenueController.m"], "changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]", "a switch row reports its item and state")
local title_only_report, title_only_emit = check_and_emit(replace(mapped_text, 'subtitle={item.subtitle} accessory="disclosure" onPress={{select: true}}', 'titleStyle="bold17"'))
expect(#title_only_report.errors == 0, "a title-only Cell passes the checker", table.concat(title_only_report.errors, "; "))
expect_has(title_only_emit()["UGVenueController.m"], "title:item.title subtitle:nil action:nil] styledWithTitleStyle:UGTableTextStyleBold17", "a title-only Cell is a styled row with no subtitle and no action")
local variant_text = replace(replace(replace(mapped_text, 'item: {userId: "int64", title: "text", subtitle: "text"},', 'item: {userId: "int64", title: "text", subtitle: "text", position: "int64", isFirst: "bool"},'), 'subtitle: {from: ["first", "second"], via: "AcmeJoin"}}}', 'subtitle: {from: ["first", "second"], via: "AcmeJoin"}, position: {position: true}, isFirst: {from: "id", via: "AcmeIsFirst"}}}'), '<Cell title={item.title} subtitle={item.subtitle} accessory="disclosure" onPress={{select: true}} />', '<Cell when={item.isFirst} title={item.title} subtitle={item.subtitle} />\n        <Cell when={item.isFirst} title={item.title} accessory="avatar" userId={item.userId} />')
local variant_report, variant_emit = check_and_emit(variant_text)
expect(#variant_report.errors == 0, "a list takes several row templates picked by when", table.concat(variant_report.errors, "; "))
local variant_files = variant_emit()
expect_has(variant_files["UGVenueController.m"], "if (item.isFirst) [section1 addRow:[UGTableRow subtitleRowWithIdentifier:", "each row template is added when its item field is set")
expect_has(variant_files["UGVenueController.m"], "subtitle:item.subtitle action:nil]", "a subtitle Cell without onPress has no action")
expect_has(variant_files["UGVenueListBridge.m"], "NSUInteger position = 0;", "a position field counts the models")
expect_has(variant_files["UGVenueListBridge.m"], "item.position = (long long)position;", "a position field is the model's index")
expect(#check_and_emit(replace(variant_text, '<Cell when={item.isFirst} title={item.title} subtitle={item.subtitle} />', '<Cell title={item.title} subtitle={item.subtitle} />')).errors > 0, "several row templates each need a when")
local link_text = replace(replace(mapped_text, 'subtitle={item.subtitle} accessory="disclosure" onPress', 'accessory="link" onPress'), 'title: {from: "title", via: "AcmeText"}', 'title: {from: "self", via: "AcmeWhole"}')
local link_report, link_emit = check_and_emit(link_text)
expect(#link_report.errors == 0, "a link Cell and a whole-model field pass the checker", table.concat(link_report.errors, "; "))
local link_files = link_emit()
expect_has(link_files["UGVenueController.m"], "[UGTableRow linkRowWithIdentifier:", "a link Cell is a link row")
expect_has(link_files["UGVenueController.m"], "tone:UGTableRowToneAccent action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]", "a link row is accent and selects its item")
expect_has(link_files["UGVenueListBridge.m"], "item.title = AcmeWhole(model);", "a self field passes the whole model to its converter")
expect(#check_and_emit(replace(link_text, 'from: "self", via: "AcmeWhole"', 'from: "self"')).errors > 0, "a self field needs a converter")
local object_report = check_and_emit(replace(replace(mapped_text, 'access: "dictionary"', 'access: "object"'), 'from: "id", via: "AcmeInt64"', 'from: "identifier"'))
expect(#object_report.errors == 0, "an object field reads a property directly", table.concat(object_report.errors, "; "))

end

do
local multi_text = [[
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {first: {list: "item"}, second: {list: "item"}, isLoading: "bool"},
  item: {userId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  lists: {
    first: {model: "AcmeRecord", access: "dictionary", loading: "isLoading", imports: ["AcmeConverters.h"],
      fields: {userId: {from: "id", via: "AcmeInt64"}, title: {from: "title", via: "AcmeText"}}},
    second: {model: "AcmeOther", access: "object", imports: ["AcmeOther.h"],
      fields: {userId: {from: "identifier"}, title: {from: "name", via: "AcmeText"}}},
  },
};

export default (
  <Screen title={{key: "Venue.Title"}} tableStyle="plain" fidelity="settings_grouped_reload">
    <Section header={{key: "Venue.Title"}} status={{loading: {key: "Venue.Title"}}}>
      <FlatList data={dto.first} keyExtractor="userId">
        <Cell title={item.title} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section>
      <FlatList data={dto.second} keyExtractor="userId">
        <Cell title={item.title} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
]]
local multi_report, multi_emit = check_and_emit(multi_text)
expect(#multi_report.errors == 0, "a screen with two lists passes the checker", table.concat(multi_report.errors, "; "))
local multi_files = multi_emit()
local multi_h = multi_files["UGVenueListBridge.h"]
local multi_m = multi_files["UGVenueListBridge.m"]
expect(multi_h ~= nil and multi_m ~= nil, "a screen with two lists gets a list bridge")
expect_has(multi_h, "- (void)loadModelsWithCompletion:(void (^)(UGVenueModels *container, NSError *error))completion;", "the handler loads every list in one call into a typed container")
expect_has(multi_files["UGVenueModels.h"], "@property (nonatomic, copy) NSArray *first;", "the container holds the models of the first list")
expect_has(multi_files["UGVenueModels.h"], "@property (nonatomic, copy) NSArray *second;", "the container holds the models of the second list")
expect_has(multi_h, "- (void)selectFirstModel:(AcmeRecord *)model;", "the handler selects a model of the first list")
expect_has(multi_h, "- (void)selectSecondModel:(AcmeOther *)model;", "the handler selects a model of the second list")
expect_has(multi_h, "@property (nonatomic, copy) NSArray *firstModels;", "the bridge holds the models of each list")
expect_has(multi_h, "@property (nonatomic, assign) NSUInteger listIndex;", "an item knows its list")
expect_has(multi_m, "item.userId = AcmeInt64(model[@\"id\"]);", "the first list reads a dictionary")
expect_has(multi_m, "item.userId = model.identifier;", "the second list reads an object")
expect_has(multi_m, "content.isLoading = !self.loaded;", "the loading flag is shared")
expect_has(multi_m, "strongSelf.secondModels = error ? nil : container.second;", "each list takes its models from the typed container")
expect_has(multi_m, "[self.handler selectSecondModel:(AcmeOther *)listItem.model];", "a selection goes to its list's handler method")
do
local change_multi_report, change_multi_emit = check_and_emit(replace(multi_text, '<Cell title={item.title} accessory="disclosure" onPress={{select: true}} />\n      </FlatList>\n    </Section>\n  </Screen>', '<Component data={{type: "AcmeRowData", factory: "dataWithTitle:changed:", args: [item.title]}} height={52} onChange={{change: true}} />\n      </FlatList>\n    </Section>\n  </Screen>'))
expect(#change_multi_report.errors == 0, "a Component change in one of two lists passes the checker", table.concat(change_multi_report.errors, "; "))
local change_multi_files = change_multi_emit()
local change_multi_m = change_multi_files["UGVenueListBridge.m"]
local _, change_count = change_multi_m:gsub("%- %(void%)changeItem:", "")
expect(change_count == 1, "a list bridge with two lists defines changeItem:value: once", tostring(change_count))
expect_has(change_multi_m, "[self.handler changeSecondModel:(AcmeOther *)listItem.model value:value];", "a change goes to its list's handler method")
end
do
local text_multi_report, text_multi_emit = check_and_emit(replace(multi_text, '<Cell title={item.title} accessory="disclosure" onPress={{select: true}} />\n      </FlatList>\n    </Section>\n  </Screen>', '<TextInput value={item.title} placeholder={{key: "Venue.Title"}} onChangeText={{change: true}} focus={item.selected} marked={item.selected} onMark={{mark: true}} removable={item.selected} removeTitle={{key: "Venue.Title"}} onRemove={{remove: true}} />\n      </FlatList>\n    </Section>\n  </Screen>'))
expect(#text_multi_report.errors == 0, "an editable list row passes the checker", table.concat(text_multi_report.errors, "; "))
local text_multi_files = text_multi_emit()
expect_has(text_multi_files["UGVenueController.m"], "changed:^(NSString *text) { [weakSelf.bridge changeItem:item text:text]; }]", "an editable row sends its text with its item")
expect_has(text_multi_files["UGVenueController.m"], "markedWhen:item.selected tappedWith:^{ [weakSelf.bridge markItem:item]; }]", "an editable row can carry a marker")
expect_has(text_multi_files["UGVenueController.m"], "removableWhen:item.selected title:UGStr_Venue_Title() action:^{ [weakSelf.bridge removeItem:item]; }]", "an editable row can be removed by a swipe")
expect_has(text_multi_files["UGVenueListBridge.h"], "- (void)changeSecondModel:(AcmeOther *)model text:(NSString *)text;", "the handler receives the edited text of its list")
expect_has(text_multi_files["UGVenueListBridge.h"], "- (void)markSecondModel:(AcmeOther *)model;", "the handler receives the marker tap of its list")
expect_has(text_multi_files["UGVenueListBridge.m"], "[self.handler changeSecondModel:(AcmeOther *)listItem.model text:text];", "the list bridge forwards the text to its list")
local _, text_count = text_multi_files["UGVenueListBridge.m"]:gsub("%- %(void%)changeItem:", "")
expect(text_count == 1, "the list bridge defines changeItem:text: once", tostring(text_count))
local phone_report, phone_emit = check_and_emit(replace(multi_text, '<Cell title={item.title} accessory="disclosure" onPress={{select: true}} />\n      </FlatList>\n    </Section>\n  </Screen>', '<TextInput title={item.title} titleColumn value={item.title} onChangeText={{change: true}} prefill="+" onFocus={{focus: true}} onPress={{select: true}} tone="muted" sanitize="phone" removeControl removable={item.selected} removeTitle={{key: "Venue.Title"}} onRemove={{remove: true}} />\n      </FlatList>\n    </Section>\n  </Screen>'))
expect(#phone_report.errors == 0, "a phone entry row passes the checker", table.concat(phone_report.errors, "; "))
local phone_files = phone_emit()
local phone_controller = phone_files["UGVenueController.m"]
expect_has(phone_controller, "textRowWithIdentifier:[NSString stringWithFormat:@\"section2_%lld\", (long long)item.userId] title:item.title text:item.title", "a list text row takes a title")
expect_has(phone_controller, "] withTitleColumn] prefilledWith:@\"+\"]", "a text row can have a title column and a prefill")
expect_has(phone_controller, "focusedWith:^{ [weakSelf.bridge focusItem:item]; }]", "a text row reports its focus with its item")
expect_has(phone_controller, "tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]", "a text row can be tapped")
expect_has(phone_controller, "withRemoveControl]", "a text row can show the inline remove control")
expect_has(phone_files["UGVenueListBridge.h"], "- (void)focusSecondModel:(AcmeOther *)model;", "the handler receives the focus of its list")
local text_stray_report, text_stray_emit = check_and_emit(replace(multi_text, '<Cell title={item.title} accessory="disclosure" onPress={{select: true}} />\n      </FlatList>\n    </Section>\n  </Screen>', '<TextInput value={item.title} onChangeText={{change: true}} marked={item.selected} />\n      </FlatList>\n    </Section>\n  </Screen>'))
expect(#text_stray_report.errors == 0 and refused(text_stray_emit), "a marker without its tap is refused by the emitter")
end
local quiet_report, quiet_emit = check_and_emit(replace(multi_text, [[<Cell title={item.title} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>]], [[<Cell title={item.title} accessory="disclosure" onPress={delegate.openSecond} />
      </FlatList>
    </Section>
  </Screen>]]))
expect(#quiet_report.errors == 0, "a list whose rows select nothing passes the checker", table.concat(quiet_report.errors, "; "))
local quiet_files = quiet_emit()
expect_has(quiet_files["UGVenueListBridge.h"], "- (void)selectFirstModel:(AcmeRecord *)model;", "a list whose rows select keeps its select handler")
expect(not quiet_files["UGVenueListBridge.h"]:find("selectSecondModel", 1, true), "a list whose rows select nothing has no select handler")
expect(not quiet_files["UGVenueListBridge.m"]:find("selectSecondModel", 1, true), "a list whose rows select nothing has no select dispatch")
expect(#check_and_emit(replace(multi_text, "lists: {", "list: {items: \"first\", model: \"AcmeRecord\", access: \"dictionary\", fields: {}},\n  lists: {")).errors > 0, "list and lists are not both used")
expect(#check_and_emit(replace(multi_text, 'title: {from: "name", via: "AcmeText"}', 'title: {from: "name"}')).errors == 0, "an object field reads a property directly")
expect(#check_and_emit(replace(multi_text, 'loading: "isLoading", ', '')).errors > 0, "a content field with no source is a checker error in lists")
end

do
local chips_source = io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "chips.tsx"))
local function chips_check(text)
    local module = reader.parse_module(text, "chips.tsx")
    local report = checker.check_module(module, catalog, "chips.tsx")
    return report, function ()
        return screen.emit_screen(module, report, "Chips", options)
    end
end
local chips_report, chips_emit = chips_check(chips_source)
expect(#chips_report.errors == 0, "the chips fixture passes the checker", table.concat(chips_report.errors, "; "))
local chips_files = chips_emit()
local chips_controller = chips_files["UGChipsController.m"]
expect_has(chips_controller, '#import "UGChipsStrip.h"', "a bar imports the chips view")
expect_has(chips_controller, '#import "UGTitledButton.h"', "a bar imports the titled button view")
expect_has(chips_controller, '#import "UGBarSlot.h"', "a bar imports its slot data")
expect_has(chips_controller, "UGBarSlotData *barData1 = [UGBarSlotData barWithHeight:34];", "a bar height is a number of points")
expect_has(chips_controller, "UGBarSlotData *barData2 = [UGBarSlotData barWithHeight:(CGFloat)scopeHeight];", "a bar height is a bridge number")
expect_has(chips_controller, "section1.headerSlotData = barData1;\n\tsection1.headerSlotHeight = barData1.height;", "a section bar fills its header slot")
expect_has(chips_controller, "barData1Chip1.action = ^(NSInteger value) { [weakSelf.bridge selectChatType:value]; };", "a text chips strip sends the tapped index")
expect_has(chips_controller, "[barData1Chip1Chips addObject:[UGChip chipWithTitle:chatTitles[barData1Chip1Index] image:nil selected:(barData1Chip1Index == chatType)]];", "a text chips strip selects the int field")
expect_has(chips_controller, "for (id<UGChipsItem> item in content.tags) {", "an image chips strip iterates the list field")
expect_has(chips_controller, "[barData1Chip2Chips addObject:[UGChip chipWithTitle:item.title image:(UIImage *)item.image selected:item.selected]];", "an image chips strip takes title, image and selected from the item")
expect_has(chips_controller, "barData1Button1.title = scopeTitle;\n\tbarData1Button1.selected = scoped;", "a compact button takes its title and selected from bindings")
expect_has(chips_controller, "barData1Button1.action = ^{ [weakSelf.bridge leaveScope]; [weakSelf refreshScreen]; };", "a compact button calls its no-argument delegate")
expect_has(chips_controller, "barData1Button1.hidden = !(scoped);", "a bar child takes a visibility binding")
expect_has(chips_controller, "barData2Button1.sheetAction = ^(UIView *fromView) { [weakSelf.bridge senderOptionsWithCompletion:^(NSArray *titles) {", "a sheet reads its options at tap time")
expect_has(chips_controller, "presentChoiceWithTitle:sheetTitle titles:titles target:fromView fromRect:fromView.bounds inView:fromView selected:^(NSInteger index) { [weakSelf.bridge applySender:index]; }", "a sheet reuses the choice presentation and sends the index")
expect_has(chips_files["UGChipsBridge.h"], "- (void)senderOptionsWithCompletion:(void (^)(NSArray *titles))completion;", "a sheet getter takes a completion block")
expect_has(chips_files["UGChipsBridge.h"], "@property (nonatomic, readonly, assign) BOOL selected;", "an image chips list uses the standard item selection flag")
expect_has(chips_files["UGChipsListBridge.m"], "item.selected = [self.handler isSelectedModel:model];", "the item selection flag is filled by the list handler")
for name, text in pairs(chips_files) do
    expect(not has(text, "//") and not has(text, "/*"), "chips generated " .. name .. " has no comments")
end
local function chips_variant(old, new)
    local text = replace(chips_source, old, new)
    local variant_report, variant_emit = chips_check(text)
    return variant_report, variant_emit
end
local sheet_bad = chips_variant("options: dto.senderOptions", "options: dto.scoped")
expect(#sheet_bad.errors > 0, "sheet options that are not texts are refused by the checker", table.concat(sheet_bad.errors, "; "))
local sheet_no_title = chips_variant("sheet={{title: dto.sheetTitle, options: dto.senderOptions, onSelect: delegate.applySender}}", "sheet={{options: dto.senderOptions, onSelect: delegate.applySender}}")
expect(#sheet_no_title.errors > 0, "a sheet without a title is refused by the checker", table.concat(sheet_no_title.errors, "; "))
local sheet_extra = chips_variant("options: dto.senderOptions, onSelect: delegate.applySender}}", "options: dto.senderOptions, onSelect: delegate.applySender, extra: 1}}")
expect(#sheet_extra.errors > 0, "a sheet with an unknown key is refused by the checker", table.concat(sheet_extra.errors, "; "))
local sheet_select = chips_variant("onSelect: delegate.applySender}}", "onSelect: 3}}")
expect(#sheet_select.errors > 0, "a sheet onSelect that is not a delegate is refused by the checker", table.concat(sheet_select.errors, "; "))
local items_text = chips_variant("items={dto.chatTitles}", "items={dto.scopeTitle}")
expect(#items_text.errors == 0 and refused(items_text), "chips of a text field are refused by the emitter")
local selected_missing = chips_variant("selected={dto.chatType} ", "")
expect(#selected_missing.errors == 0 and refused(selected_missing), "text chips without selected are refused by the emitter")
local selected_bool = chips_variant("selected={dto.chatType}", "selected={dto.scoped}")
expect(#selected_bool.errors > 0, "text chips with a bool selected are refused by the checker", table.concat(selected_bool.errors, "; "))
local image_selected = chips_variant("items={dto.tags} onChange", "items={dto.tags} selected={dto.chatType} onChange")
expect(#image_selected.errors == 0 and refused(image_selected), "image chips with a selected prop are refused by the emitter")
local image_type = chips_variant('image: "object"', 'image: "text"')
expect(#image_type.errors == 0 and refused(image_type), "image chips whose image field is not an object are refused by the emitter")
local bar_child = chips_variant("<Chips items={dto.chatTitles} selected={dto.chatType} onChange={delegate.selectChatType} />", '<Cell title={{key: "Search.Title"}} onPress={delegate.leaveScope} />')
expect(#bar_child.errors == 0 and refused(bar_child), "a Bar with a row child is refused by the emitter")
local bar_double = chips_variant("</Bar>", "</Bar>\n        <Bar height={34} />")
expect(#bar_double.errors == 0 and refused(bar_double), "two bars in one Section are refused by the emitter")
local screen_bar = replace(chips_source, '<Section>\n      <Bar height={34}>', '<Bar height={34}>')
screen_bar = replace(screen_bar, '      </Bar>\n    </Section>\n    <Section header=', '      </Bar>\n    <Section header=')
local screen_bar_report, screen_bar_emit = chips_check(screen_bar)
expect(#screen_bar_report.errors == 0 and not refused(screen_bar_emit), "a Screen bar fills the table header slot", table.concat(screen_bar_report.errors, "; "))
expect_has(screen_bar_emit()["UGChipsController.m"], "screen.tableHeaderSlotData = barData1;", "a Screen bar is assigned to the table header slot")
local screen_slot = replace(chips_source, '<Screen title={{key: "Search.Title"}} tableStyle="plain"', '<Screen title={{key: "Search.Title"}} tableHeader={{type: "AcmeData", factory: "data", args: [], height: 34}} tableStyle="plain"')
screen_slot = replace(screen_slot, '<Section>\n      <Bar height={34}>', '<Bar height={34}>')
screen_slot = replace(screen_slot, '      </Bar>\n    </Section>\n    <Section header=', '      </Bar>\n    <Section header=')
local screen_slot_report, screen_slot_emit = chips_check(screen_slot)
expect(#screen_slot_report.errors == 0 and refused(screen_slot_emit), "a Screen with a tableHeader and a Bar is refused by the emitter")
local bar_slot = chips_variant('<Section>\n      <Bar height={34}>', '<Section headerSlot={{type: "AcmeData", factory: "data", args: [], height: 34}}>\n      <Bar height={34}>')
expect(#bar_slot.errors == 0 and refused(bar_slot), "a Section with a headerSlot and a Bar is refused by the emitter")
local bar_height = chips_variant('<Bar height={34}>', '<Bar height="34">')
expect(#bar_height.errors > 0, "a bar height that is not a number is refused by the checker", table.concat(bar_height.errors, "; "))
end

PICKER = {}
PICKER.source = io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "photo_chooser.tsx"))
function PICKER.check(text)
    local module = reader.parse_module(text, "photo_chooser.tsx")
    local report = checker.check_module(module, catalog, "photo_chooser.tsx")
    return report, function ()
        return screen.emit_screen(module, report, "PhotoChooser", options)
    end
end
function PICKER.variant(old, new)
    local text = replace(PICKER.source, old, new)
    local report, emit = PICKER.check(text)
    return {report = report, emit = emit, controller = function () return emit()["UGPhotoChooserController.m"] end}
end

do
local base = PICKER.variant("import type", "import type")
expect(#base.report.errors == 0, "the image picker fixture passes the checker", table.concat(base.report.errors, "; "))
local picker_files = base.emit()
local picker_controller = picker_files["UGPhotoChooserController.m"]
expect_has(picker_controller, '#import "AcmeImagePicker.h"', "an image picker imports its runtime view")
expect_has(picker_controller, "AcmeImagePicker *imagePicker = [AcmeImagePicker imagePicker];", "an image picker is built by its registered factory")
expect_has(picker_controller, "imagePicker.placeholder = AcmeImagePickerPlaceholderProfile;", "an image picker takes its placeholder art from the registration")
expect_has(picker_controller, "imagePicker.image = (UIImage *)content.photo;", "an image picker takes its image from an object field with its type")
expect_has(picker_controller, "imagePicker.pickAction = ^(UIImage *image) { [weakSelf.bridge photoPicked:image]; [weakSelf refreshScreen]; };", "the picked image goes back to the bridge")
expect_has(picker_files["UGPhotoChooserBridge.h"], "- (void)photoPicked:(UIImage *)image;", "the pick delegate takes a UIImage")
expect_has(picker_controller, "imagePicker.sourceTitles = @[UGStr_Acme_TakePhoto(), UGStr_Acme_ChooseFromGallery()];", "the source sheet takes localized titles")
expect_has(picker_controller, "imagePicker.sourceTypes = @[@(AcmeImageSourceCamera), @(AcmeImageSourceLibrary)];", "the source sheet takes the source kinds")
expect_has(picker_controller, "imagePicker.addCaption = UGStr_Acme_PhotoAdd();", "the add caption reaches the header")
expect_has(picker_controller, "imagePicker.photoCaption = UGStr_Acme_PhotoPhoto();", "the photo caption reaches the header")
expect_has(picker_controller, "imagePicker.height = 112;", "the header height defaults to the old header's height")
expect_has(picker_controller, 'AcmeImagePickerField *imagePickerChild1 = [AcmeImagePickerField fieldWithIdentifier:@"first"];', "a name field is a registered descriptor inside the header")
expect_has(picker_controller, "imagePickerChild1.value = content.firstName;", "a name field takes its value from the contract")
expect_has(picker_controller, "imagePickerChild1.valueChanged = ^(NSString *text) { [weakSelf.bridge setFirstName:text]; [weakSelf refreshScreen]; };", "a name field sends its edited text to the bridge")
expect_has(picker_controller, "imagePickerChild1.returnKey = AcmeFieldReturnKeyNext;", "a name field chains the return key")
expect_has(picker_controller, "imagePickerChild1.maxLength = 64;", "a name field takes a maximum length")
expect_has(picker_controller, "imagePicker.fields = @[imagePickerChild1, imagePickerChild2];", "both name fields go into the header")
expect_has(picker_controller, "imagePicker.hidden = !(content.showsPicker);", "a visibility binding hides the image picker")
expect_has(picker_controller, "screen.tableHeaderSlotData = imagePicker;", "an image picker fills the table header slot")
expect_has(picker_controller, "screen.tableHeaderSlotHeight = imagePicker.hidden ? 0 : imagePicker.height;", "a hidden image picker takes no slot height")
expect_has(picker_controller, "[screen addSection:section1];", "the following section is still emitted")
expect(not has(picker_controller, "section1.headerSlotData"), "an image picker does not touch a section's header slot")
for name, text in pairs(picker_files) do
    expect(not has(text, "//") and not has(text, "/*"), "image picker generated " .. name .. " has no comments")
end
local generic = PICKER.variant('placeholder="profile"', 'placeholder="generic"')
expect(#generic.report.errors == 0 and not refused(generic.emit), "the generic placeholder is accepted", table.concat(generic.report.errors, "; "))
expect_has(generic.controller(), "imagePicker.placeholder = AcmeImagePickerPlaceholderGeneric;", "the generic placeholder reaches the header data")
local bound_height = PICKER.variant("height={112}", "height={dto.headerHeight}")
expect(#bound_height.report.errors == 0 and not refused(bound_height.emit), "a bound header height is accepted", table.concat(bound_height.report.errors, "; "))
expect_has(bound_height.controller(), "imagePicker.height = (CGFloat)content.headerHeight;", "the header height can be a binding")
local shown = PICKER.variant(' when={dto.showsPicker}', '')
expect(#shown.report.errors == 0 and not refused(shown.emit), "an image picker without a visibility binding is accepted", table.concat(shown.report.errors, "; "))
expect_has(shown.controller(), "screen.tableHeaderSlotHeight = imagePicker.height;", "a shown image picker always takes its full height")
local no_captions = PICKER.variant(' addCaption={{key: "Acme.PhotoAdd"}} photoCaption={{key: "Acme.PhotoPhoto"}}', '')
expect(#no_captions.report.errors == 0 and not refused(no_captions.emit), "an image picker without captions is accepted", table.concat(no_captions.report.errors, "; "))
expect(not has(no_captions.controller(), "imagePicker.addCaption"), "captions are not emitted when they are left out")
end

do
local no_fields = replace(PICKER.source, '      <TextInput id="first" value={dto.firstName} placeholder={{key: "Acme.FirstNamePlaceholder"}}\n        onChangeText={delegate.setFirstName} returns="next" maxLength={64} />\n      <TextInput id="last" value={dto.lastName} placeholder={{key: "Acme.LastNamePlaceholder"}}\n        onChangeText={delegate.setLastName} />\n', '')
local no_fields_report, no_fields_emit = PICKER.check(no_fields)
expect(#no_fields_report.errors == 0 and not refused(no_fields_emit), "an image picker with no name fields is accepted", table.concat(no_fields_report.errors, "; "))
expect(not has(no_fields_emit()["UGPhotoChooserController.m"], "imagePicker.fields"), "no field array is emitted when the header has no name fields")
local missing_image = PICKER.variant("image={dto.photo} ", "")
expect(#missing_image.report.errors > 0, "an image picker without an image is refused by the checker", table.concat(missing_image.report.errors, "; "))
local image_type = PICKER.variant('photo: "object"', 'photo: "text"')
expect(#image_type.report.errors == 0 and refused(image_type.emit), "an image field that is not an object is refused by the emitter")
local image_literal = PICKER.variant("image={dto.photo}", 'image="profile"')
expect(#image_literal.report.errors > 0, "an image that is not a binding is refused by the checker", table.concat(image_literal.report.errors, "; "))
local missing_pick = PICKER.variant("onPick={delegate.photoPicked} ", "")
expect(#missing_pick.report.errors > 0, "an image picker without a pick delegate is refused by the checker", table.concat(missing_pick.report.errors, "; "))
local wrong_pick = PICKER.variant("onPick={delegate.photoPicked}", "onPick={delegate.openDetail}")
expect(#wrong_pick.report.errors > 0, "a pick delegate that takes no image is refused by the checker", table.concat(wrong_pick.report.errors, "; "))
local bad_pick = PICKER.variant("onPick={delegate.photoPicked}", "onPick={3}")
expect(#bad_pick.report.errors > 0, "a pick event that is not a delegate is refused by the checker", table.concat(bad_pick.report.errors, "; "))
local missing_sources = PICKER.variant(' sources={{camera: {key: "Acme.TakePhoto"}, library: {key: "Acme.ChooseFromGallery"}}}', '')
expect(#missing_sources.report.errors > 0, "an image picker without sources is refused by the checker", table.concat(missing_sources.report.errors, "; "))
local empty_sources = PICKER.variant('sources={{camera: {key: "Acme.TakePhoto"}, library: {key: "Acme.ChooseFromGallery"}}}', 'sources={{}}')
expect(#empty_sources.report.errors == 0 and refused(empty_sources.emit), "an image picker with no source is refused by the emitter")
end

do
local unknown_source = PICKER.variant('sources={{camera: {key: "Acme.TakePhoto"}, library: {key: "Acme.ChooseFromGallery"}}}', 'sources={{saved: {key: "Acme.TakePhoto"}}}')
expect(#unknown_source.report.errors == 0 and refused(unknown_source.emit), "an unknown photo source is refused by the emitter")
local bad_source_title = PICKER.variant('camera: {key: "Acme.TakePhoto"}', "camera: dto.photo")
expect(#bad_source_title.report.errors == 0 and refused(bad_source_title.emit), "a source title that is not text is refused by the emitter")
local bad_placeholder = PICKER.variant('placeholder="profile"', 'placeholder="round"')
expect(#bad_placeholder.report.errors > 0, "an unknown placeholder art is refused by the checker", table.concat(bad_placeholder.report.errors, "; "))
local bad_height = PICKER.variant("height={112}", 'height="112"')
expect(#bad_height.report.errors > 0, "a header height that is not a number is refused by the checker", table.concat(bad_height.report.errors, "; "))
local bad_caption = PICKER.variant('addCaption={{key: "Acme.PhotoAdd"}}', "addCaption={dto.photo}")
expect(#bad_caption.report.errors > 0, "a caption that is not text is refused by the checker", table.concat(bad_caption.report.errors, "; "))
local nested = replace(PICKER.source, '    <ImagePicker image=', '    <Section>\n      <ImagePicker image=')
nested = replace(nested, '    </ImagePicker>', '      </ImagePicker>\n    </Section>')
local nested_report = PICKER.check(nested)
expect(#nested_report.errors > 0, "an image picker inside a section is refused by the checker", table.concat(nested_report.errors, "; "))
local two = replace(PICKER.source, '    <Section header=', '    <ImagePicker image={dto.photo} onPick={delegate.photoPicked} sources={{camera: {key: "Acme.TakePhoto"}}} />\n    <Section header=')
local two_report = PICKER.check(two)
expect(#two_report.errors == 0 and refused(function () return two_report[2]() end), "two image pickers are refused by the emitter")
local with_table_header = replace(PICKER.source, '<Screen title={{key: "Acme.Title"}}', '<Screen title={{key: "Acme.Title"}} tableHeader={{type: "AcmeData", factory: "data", args: [], height: 34}}')
local with_table_header_report = PICKER.check(with_table_header)
expect(#with_table_header_report.errors == 0 and refused(function () return with_table_header_report[2]() end), "a tableHeader and an image picker are refused together")
end

do
local with_bar = replace(PICKER.source, '    <Section header=', '    <Bar height={34} />\n    <Section header=')
local with_bar_report = PICKER.check(with_bar)
expect(#with_bar_report.errors == 0 and refused(function () return with_bar_report[2]() end), "a bar and an image picker are refused together")
local wrong_child = PICKER.variant('<TextInput id="first"', '<Cell title={dto.detail}')
expect(#wrong_child.report.errors > 0, "an image picker with a row child is refused by the checker", table.concat(wrong_child.report.errors, "; "))
local field_no_id = PICKER.variant('id="first" ', '')
expect(#field_no_id.report.errors == 0 and refused(field_no_id.emit), "a name field without an id is refused by the emitter")
local field_no_value = PICKER.variant("value={dto.firstName} ", "")
expect(#field_no_value.report.errors == 0 and refused(field_no_value.emit), "a name field without a value is refused by the emitter")
local field_wrong_change = PICKER.variant("onChangeText={delegate.setFirstName}", "onChangeText={delegate.openDetail}")
expect(#field_wrong_change.report.errors > 0, "a name field whose change delegate takes no text is refused by the checker", table.concat(field_wrong_change.report.errors, "; "))
local field_bad_return = PICKER.variant('returns="next"', 'returns="arrow"')
expect(#field_bad_return.report.errors > 0, "a name field with an unknown return key is refused by the checker", table.concat(field_bad_return.report.errors, "; "))
end

do
local profile_source = io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "profile_header.tsx"))
local function profile_check(text)
    local module = reader.parse_module(text, "profile_header.tsx")
    local report = checker.check_module(module, catalog, "profile_header.tsx")
    return report, function ()
        return screen.emit_screen(module, report, "ProfileHeader", options)
    end
end
local function profile_variant(old, new)
    local text = replace(profile_source, old, new)
    local report, emit = profile_check(text)
    return {report = report, emit = emit, controller = function () return emit()["UGProfileHeaderController.m"] end}
end
local base = profile_variant("import type", "import type")
expect(#base.report.errors == 0, "the profile header fixture passes the checker", table.concat(base.report.errors, "; "))
local profile_files = base.emit()
local profile_controller = profile_files["UGProfileHeaderController.m"]
expect_has(profile_controller, '#import "AcmeProfileHeaderData.h"', "a profile header imports its registered class")
expect_has(profile_controller, "AcmeProfileHeaderData *profileHeader = [AcmeProfileHeaderData profileHeaderWithVariant:AcmeProfileHeaderVariantUser];", "a profile header is built with its variant")
expect_has(profile_controller, "profileHeader.userId = content.peerId;", "a user profile header takes its userId from an int64 field")
expect_has(profile_controller, "profileHeader.title = content.name;", "a profile header takes its title from a text field")
expect_has(profile_controller, "profileHeader.badge = content.badgeGlyph;", "a profile header takes its badge glyph from a text field")
expect_has(profile_controller, "profileHeader.badgeTone = AcmeProfileBadgeToneAccent;", "a badge tone reaches the header data")
expect_has(profile_controller, "profileHeader.badgeImage = (UIImage *)content.badgeImage;", "a profile header takes its badge image from an object field")
expect_has(profile_controller, "profileHeader.detail = content.badgeDetail;", "a profile header takes its detail line from a text field")
expect(not has(profile_controller, "profileHeader.badgeAnimation"), "an image badge does not emit an animation field")
expect_has(profile_controller, "profileHeader.status = content.status;", "a profile header takes its status from a text field")
expect_has(profile_controller, "profileHeader.avatarAction = ^{ [weakSelf.bridge avatarTapped]; [weakSelf refreshScreen]; };", "the avatar tap calls its no-argument delegate")
expect_has(profile_controller, "profileHeader.photoAction = ^{ [weakSelf.bridge photoOpened]; [weakSelf refreshScreen]; };", "the photo tap calls its no-argument delegate")
expect_has(profile_controller, "profileHeader.statusAction = ^{ [weakSelf.bridge statusTapped]; [weakSelf refreshScreen]; };", "the status tap calls its no-argument delegate")
expect_has(profile_controller, "screen.tableHeaderSlotData = profileHeader;", "a profile header fills the table header slot")
expect_has(profile_controller, "screen.tableHeaderSlotHeight = profileHeader.height;", "a profile header fills the table header height")
expect(not has(profile_controller, "section1.headerSlotData"), "a profile header does not touch a section's header slot")
for name, text in pairs(profile_files) do
    expect(not has(text, "//") and not has(text, "/*"), "profile header generated " .. name .. " has no comments")
end
local group = profile_variant('variant="user"', 'variant="group"')
expect(#group.report.errors == 0 and not refused(group.emit), "the group variant is accepted", table.concat(group.report.errors, "; "))
expect_has(group.controller(), "profileHeaderWithVariant:AcmeProfileHeaderVariantGroup", "a group profile header uses the group variant")
local chat = profile_variant("userId={dto.peerId}", "chatId={dto.chatPeerId}")
expect(#chat.report.errors == 0 and not refused(chat.emit), "a chat profile header is accepted", table.concat(chat.report.errors, "; "))
expect_has(chat.controller(), "profileHeader.chatId = content.chatPeerId;", "a chat profile header takes its chatId from an int64 field")
expect_has(chat.controller(), "profileHeader.chat = YES;", "a chat profile header marks its avatar as a chat")
local bound_height = profile_variant('badgeTone="accent"', 'badgeTone="accent" height={dto.headerHeight}')
expect(#bound_height.report.errors == 0 and not refused(bound_height.emit), "a bound header height is accepted", table.concat(bound_height.report.errors, "; "))
expect_has(bound_height.controller(), "profileHeader.height = (CGFloat)content.headerHeight;", "a profile header height can be a binding")
local literal_height = profile_variant('badgeTone="accent"', 'badgeTone="accent" height={100}')
expect(#literal_height.report.errors == 0 and not refused(literal_height.emit), "a literal header height is accepted", table.concat(literal_height.report.errors, "; "))
expect_has(literal_height.controller(), "profileHeader.height = 100;", "a profile header height can be a number")
local hidden = profile_variant('badge={dto.badgeGlyph}', 'badge={dto.badgeGlyph} when={dto.showsHeader}')
expect(#hidden.report.errors == 0 and not refused(hidden.emit), "a hidden profile header is accepted", table.concat(hidden.report.errors, "; "))
expect_has(hidden.controller(), "profileHeader.hidden = !(content.showsHeader);", "a visibility binding hides a profile header")
expect_has(hidden.controller(), "screen.tableHeaderSlotHeight = profileHeader.hidden ? 0 : profileHeader.height;", "a hidden profile header takes no slot height")
local no_tone = profile_variant(' badgeTone="accent"', '')
expect(#no_tone.report.errors == 0 and not refused(no_tone.emit), "a profile header without a badge tone is accepted", table.concat(no_tone.report.errors, "; "))
expect(not has(no_tone.controller(), "profileHeader.badgeTone"), "a badge tone is not emitted when it is left out")
local danger = profile_variant('badgeTone="accent"', 'badgeTone="danger"')
expect_has(danger.controller(), "profileHeader.badgeTone = AcmeProfileBadgeToneDanger;", "a danger badge tone reaches the header data")
local no_identity = profile_variant("userId={dto.peerId} ", "")
expect(#no_identity.report.errors == 0 and refused(no_identity.emit), "a profile header without an identity is refused by the emitter")
local both_identity = profile_variant("userId={dto.peerId}", "userId={dto.peerId} chatId={dto.chatPeerId}")
expect(#both_identity.report.errors == 0 and refused(both_identity.emit), "a profile header with both identities is refused by the emitter")
local wrong_identity = profile_variant('peerId: "int64"', 'peerId: "text"')
expect(#wrong_identity.report.errors > 0, "a profile header identity of the wrong field type is refused by the checker", table.concat(wrong_identity.report.errors, "; "))
local bad_variant = profile_variant('variant="user"', 'variant="channel"')
expect(#bad_variant.report.errors > 0, "an unknown profile header variant is refused by the checker", table.concat(bad_variant.report.errors, "; "))
local bad_tone = profile_variant('badgeTone="accent"', 'badgeTone="bright"')
expect(#bad_tone.report.errors > 0, "an unknown badge tone is refused by the checker", table.concat(bad_tone.report.errors, "; "))
local bad_badge = profile_variant('badge={dto.badgeGlyph}', 'badge={dto.showsHeader}')
expect(#bad_badge.report.errors > 0, "a badge that is not a text field is refused by the checker", table.concat(bad_badge.report.errors, "; "))
do
local animated = profile_variant("badgeImage={dto.badgeImage}", "badgeAnimation={dto.badgeAnimation}")
expect(#animated.report.errors == 0 and not refused(animated.emit), "an animated profile badge is accepted", table.concat(animated.report.errors, "; "))
expect_has(animated.controller(), "profileHeader.badgeAnimation = (UIView *)content.badgeAnimation;", "an animated badge takes its view from an object field")
expect(not has(animated.controller(), "profileHeader.badgeImage"), "an animated badge does not emit an image field")
local no_image = profile_variant(" badgeImage={dto.badgeImage}", "")
expect(#no_image.report.errors == 0 and not refused(no_image.emit), "a profile header without a badge image is accepted", table.concat(no_image.report.errors, "; "))
expect(not has(no_image.controller(), "profileHeader.badgeImage"), "a badge image is not emitted when it is left out")
local no_detail = profile_variant(" detail={dto.badgeDetail}", "")
expect(#no_detail.report.errors == 0 and not refused(no_detail.emit), "a profile header without a detail line is accepted", table.concat(no_detail.report.errors, "; "))
expect(not has(no_detail.controller(), "profileHeader.detail"), "a detail line is not emitted when it is left out")
local bad_image = profile_variant("badgeImage={dto.badgeImage}", "badgeImage={dto.badgeGlyph}")
expect(#bad_image.report.errors > 0, "a badge image bound to a text field is refused by the checker", table.concat(bad_image.report.errors, "; "))
local bad_animation = profile_variant("badgeImage={dto.badgeImage}", "badgeAnimation={dto.badgeGlyph}")
expect(#bad_animation.report.errors > 0, "a badge animation bound to a text field is refused by the checker", table.concat(bad_animation.report.errors, "; "))
local bad_detail = profile_variant("detail={dto.badgeDetail}", "detail={dto.showsHeader}")
expect(#bad_detail.report.errors > 0, "a badge detail bound to a bool field is refused by the checker", table.concat(bad_detail.report.errors, "; "))
end
local bad_event = profile_variant("onAvatarPress={delegate.avatarTapped}", "onAvatarPress={3}")
expect(#bad_event.report.errors > 0, "an avatar press that is not a delegate is refused by the checker", table.concat(bad_event.report.errors, "; "))
local nested = replace(profile_source, '    <ProfileHeader variant="user"', '    <Section>\n      <ProfileHeader variant="user"')
nested = replace(nested, 'onStatusPress={delegate.statusTapped} />', 'onStatusPress={delegate.statusTapped} />\n    </Section>')
local nested_report = profile_check(nested)
expect(#nested_report.errors > 0, "a profile header inside a section is refused by the checker", table.concat(nested_report.errors, "; "))
local two = replace(profile_source, '    <Section header=', '    <ProfileHeader variant="group" chatId={dto.chatPeerId} title={dto.name} />\n    <Section header=')
local two_report, two_emit = profile_check(two)
expect(#two_report.errors == 0 and refused(two_emit), "two profile headers are refused by the emitter")
local with_table_header = replace(profile_source, '<Screen title={{key: "Profile.Title"}}', '<Screen title={{key: "Profile.Title"}} tableHeader={{type: "AcmeData", factory: "data", args: [], height: 34}}')
local with_table_header_report, with_table_header_emit = profile_check(with_table_header)
expect(#with_table_header_report.errors == 0 and refused(with_table_header_emit), "a tableHeader and a profile header are refused together")
local function check_profile_extras()
local footer = profile_variant('<Screen title={{key: "Profile.Title"}}', '<Screen title={{key: "Profile.Title"}} footerHeight={7}')
expect(#footer.report.errors == 0 and not refused(footer.emit), "a screen footer height is accepted", table.concat(footer.report.errors, "; "))
expect_has(footer.controller(), "screen.tableFooterHeight = 7;", "a literal footer height reaches the screen")
local bound_footer = profile_variant('<Screen title={{key: "Profile.Title"}}', '<Screen title={{key: "Profile.Title"}} footerHeight={dto.headerHeight}')
expect(#bound_footer.report.errors == 0 and not refused(bound_footer.emit), "a bound footer height is accepted", table.concat(bound_footer.report.errors, "; "))
expect_has(bound_footer.controller(), "screen.tableFooterHeight = (CGFloat)content.headerHeight;", "a footer height can be a binding")
local status_date = profile_variant('status={dto.status}', 'status={dto.status} statusDate={dto.peerId}')
expect(#status_date.report.errors == 0 and not refused(status_date.emit), "a profile header status date binding is accepted", table.concat(status_date.report.errors, "; "))
expect_has(status_date.controller(), "profileHeader.statusDate = content.peerId;", "a status date binding reaches the header data")
local bad_status_date = profile_variant('status={dto.status}', 'status={dto.status} statusDate={dto.name}')
expect(#bad_status_date.report.errors > 0, "a status date bound to a text field is refused by the checker", table.concat(bad_status_date.report.errors, "; "))
local ring = profile_variant('status={dto.status}', 'status={dto.status} ring={dto.showsHeader}')
expect(#ring.report.errors == 0 and not refused(ring.emit), "a profile header ring binding is accepted", table.concat(ring.report.errors, "; "))
expect_has(ring.controller(), "profileHeader.ring = content.showsHeader;", "a ring binding reaches the header data")
local no_ring = profile_variant('status={dto.status}', 'status={dto.status} ring={false}')
expect_has(no_ring.controller(), "profileHeader.ring = NO;", "a ring can be turned off")
local bound_variant = profile_variant('variant="user"', 'variant={dto.showsHeader}')
expect(#bound_variant.report.errors == 0 and not refused(bound_variant.emit), "a bound profile header variant is accepted", table.concat(bound_variant.report.errors, "; "))
expect_has(bound_variant.controller(), "profileHeaderWithVariant:(content.showsHeader ? AcmeProfileHeaderVariantGroup : AcmeProfileHeaderVariantUser)", "a bound variant selects group when the bool is set")
local bad_variant_binding = profile_variant('variant="user"', 'variant={dto.name}')
expect(#bad_variant_binding.report.errors == 0 and refused(bad_variant_binding.emit), "a variant bound to a text field is refused by the emitter", table.concat(bad_variant_binding.report.errors, "; "))
local bound_tone = profile_variant('badgeTone="accent"', 'badgeTone={dto.status}')
expect(#bound_tone.report.errors == 0 and not refused(bound_tone.emit), "a bound badge tone is accepted", table.concat(bound_tone.report.errors, "; "))
expect_has(bound_tone.controller(), "profileHeader.badgeTone = AcmeProfileBadgeToneFromText(content.status);", "a bound badge tone resolves at runtime")
local bad_tone_binding = profile_variant('badgeTone="accent"', 'badgeTone={dto.headerHeight}')
expect(#bad_tone_binding.report.errors == 0 and refused(bad_tone_binding.emit), "a badge tone bound to a number field is refused by the emitter", table.concat(bad_tone_binding.report.errors, "; "))
local both_with_chat = profile_variant("userId={dto.peerId}", "userId={dto.peerId} chatId={dto.chatPeerId} chat={dto.showsHeader}")
expect(#both_with_chat.report.errors == 0 and not refused(both_with_chat.emit), "both identities with a chat binding are accepted", table.concat(both_with_chat.report.errors, "; "))
expect_has(both_with_chat.controller(), "profileHeader.chat = content.showsHeader;", "a chat binding reaches the header data")
local half_chat = profile_variant("userId={dto.peerId}", "userId={dto.peerId} chat={dto.showsHeader}")
expect(#half_chat.report.errors == 0 and refused(half_chat.emit), "a chat binding without both identities is refused by the emitter")
local text_identity = profile_variant("userId={dto.peerId}", "userId={dto.name}")
expect(#text_identity.report.errors > 0, "a user identity bound to a text field is refused by the checker", table.concat(text_identity.report.errors, "; "))
local literal_identity = profile_variant("userId={dto.peerId}", "userId={42}")
expect(#literal_identity.report.errors > 0, "a literal user identity is refused by the checker", table.concat(literal_identity.report.errors, "; "))
end
check_profile_extras()
end

do
local viewer_source = io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "photo_viewer.tsx"))
local function viewer_check(text)
    local module = reader.parse_module(text, "photo_viewer.tsx")
    local report = checker.check_module(module, catalog, "photo_viewer.tsx")
    return report, function ()
        return screen.emit_screen(module, report, "ProfilePhotos", options)
    end
end
local function viewer_variant(old, new)
    local text = replace(viewer_source, old, new)
    local report, emit = viewer_check(text)
    return {report = report, emit = emit, controller = function () return emit()["UGProfilePhotosController.m"] end}
end
local base = viewer_variant("import type", "import type")
expect(#base.report.errors == 0, "the photo viewer fixture passes the checker", table.concat(base.report.errors, "; "))
local viewer_files = base.emit()
local viewer_controller = viewer_files["UGProfilePhotosController.m"]
expect_has(viewer_controller, '#import "UGPhotoViewer.h"', "a photo viewer imports its runtime overlay")
expect_has(viewer_controller, "UGPhotoViewerData *photoViewer = [[UGPhotoViewerData alloc] init];", "a photo viewer is built as screen data")
expect_has(viewer_controller, "for (id<UGProfilePhotosItem> item in content.photos) {", "a photo viewer reads the list field through the item protocol")
expect_has(viewer_controller, "[viewerPhotos addObject:[UGPhotoItem photoWithImage:(UIImage *)item.image needsDownload:item.needsDownload]];", "each photo carries its image and download flag")
expect_has(viewer_controller, "photoViewer.photos = viewerPhotos;", "a photo viewer takes its photos from the list")
expect_has(viewer_controller, "photoViewer.index = photoIndex;", "a photo viewer index is an int field of the contract")
expect_has(viewer_controller, "photoViewer.pageChanged = ^(NSInteger value) { [weakSelf.bridge photoPaged:value]; };", "a page change calls its index delegate")
expect_has(viewer_controller, "photoViewer.longPressed = ^(NSInteger value, CGPoint point) { [weakSelf.bridge photoLongPressed:value point:point]; };", "a long press calls its index and point delegate")
expect_has(viewer_files["UGProfilePhotosBridge.h"], "- (void)photoLongPressed:(NSInteger)index point:(CGPoint)point;", "a long press bridge method takes the page index and point")
expect_has(viewer_controller, "photoViewer.photoRequested = ^(NSInteger value) { [weakSelf.bridge photoRequested:value]; };", "an on-demand request calls its index delegate")
expect_has(viewer_controller, "screen.photoViewerData = photoViewer;", "a photo viewer is attached to the screen")
expect_has(viewer_controller, "profileHeader.photoAction = ^{ [weakSelf.bridge photoOpened]; [weakSelf refreshScreen]; [weakSelf presentPhotoViewer]; };", "the header photo button fires its delegate and opens the viewer")
expect(not has(viewer_controller, "section1.headerSlotData"), "a photo viewer does not touch a section's header slot")
for name, text in pairs(viewer_files) do
    expect(not has(text, "//") and not has(text, "/*"), "photo viewer generated " .. name .. " has no comments")
end
local no_index = viewer_variant(" index={dto.photoIndex}", "")
expect(#no_index.report.errors == 0 and not refused(no_index.emit), "a photo viewer without an index is accepted", table.concat(no_index.report.errors, "; "))
expect(not has(no_index.controller(), "photoViewer.index"), "an index is not emitted when it is left out")
local wrong_index = viewer_variant("index={dto.photoIndex}", "index={dto.name}")
expect(#wrong_index.report.errors > 0, "an index that is not a number is refused by the checker", table.concat(wrong_index.report.errors, "; "))
local no_page = viewer_variant(" onPageChange={delegate.photoPaged}", "")
local no_long = viewer_variant(" onLongPress={delegate.photoLongPressed}", "")
local no_request = viewer_variant(" onPhotoRequest={delegate.photoRequested}", "")
expect(#no_page.report.errors == 0 and not refused(no_page.emit), "a page change delegate is optional")
expect(not has(no_page.controller(), "photoViewer.pageChanged"), "a page change delegate is not emitted when it is left out")
expect(#no_long.report.errors == 0 and not refused(no_long.emit), "a long press delegate is optional")
expect(not has(no_long.controller(), "photoViewer.longPressed"), "a long press delegate is not emitted when it is left out")
expect(#no_request.report.errors == 0 and not refused(no_request.emit), "a photo request delegate is optional")
expect(not has(no_request.controller(), "photoViewer.photoRequested"), "a photo request delegate is not emitted when it is left out")
local bad_page = viewer_variant("onPageChange={delegate.photoPaged}", "onPageChange={3}")
local bad_long = viewer_variant("onLongPress={delegate.photoLongPressed}", "onLongPress={3}")
local bad_request = viewer_variant("onPhotoRequest={delegate.photoRequested}", "onPhotoRequest={3}")
expect(#bad_page.report.errors > 0, "a page change that is not a delegate is refused by the checker", table.concat(bad_page.report.errors, "; "))
expect(#bad_long.report.errors > 0, "a long press that is not a delegate is refused by the checker", table.concat(bad_long.report.errors, "; "))
expect(#bad_request.report.errors > 0, "a photo request that is not a delegate is refused by the checker", table.concat(bad_request.report.errors, "; "))
local bad_photos = viewer_variant("photos={dto.photos}", "photos={dto.name}")
expect(#bad_photos.report.errors > 0, "photos that are not a list field are refused by the checker", table.concat(bad_photos.report.errors, "; "))
local no_photos = viewer_variant("photos={dto.photos} ", "")
expect(#no_photos.report.errors > 0, "a photo viewer without photos is refused by the checker", table.concat(no_photos.report.errors, "; "))
local bad_image = viewer_variant('item: {image: "object", needsDownload: "bool"}', 'item: {image: "text", needsDownload: "bool"}')
expect(#bad_image.report.errors == 0 and refused(bad_image.emit), "an item whose image is not an object is refused by the emitter")
local bad_flag = viewer_variant('item: {image: "object", needsDownload: "bool"}', 'item: {image: "object", needsDownload: "text"}')
expect(#bad_flag.report.errors == 0 and refused(bad_flag.emit), "an item whose download flag is not a bool is refused by the emitter")
local hidden = viewer_variant('onPhotoRequest={delegate.photoRequested}', 'onPhotoRequest={delegate.photoRequested} when={dto.showsViewer}')
expect(#hidden.report.errors == 0 and not refused(hidden.emit), "a hidden photo viewer is accepted", table.concat(hidden.report.errors, "; "))
expect_has(hidden.controller(), "photoViewer.hidden = !(showsViewer);", "a visibility binding hides a photo viewer")
local nested = replace(viewer_source, '    <PhotoViewer photos=', '    <Section>\n      <PhotoViewer photos=')
nested = replace(nested, 'onPhotoRequest={delegate.photoRequested} />', 'onPhotoRequest={delegate.photoRequested} />\n    </Section>')
local nested_report = viewer_check(nested)
expect(#nested_report.errors > 0, "a photo viewer inside a section is refused by the checker", table.concat(nested_report.errors, "; "))
local two = replace(viewer_source, '    <Section header=', '    <PhotoViewer photos={dto.photos} />\n    <Section header=')
local two_report = viewer_check(two)
expect(#two_report.errors == 0 and refused(function () return two_report[2]() end), "two photo viewers are refused by the emitter")
local avatar_open = viewer_variant("onPhotoOpen={delegate.photoOpened} ", "")
expect(#avatar_open.report.errors == 0 and not refused(avatar_open.emit), "a photo viewer opened by the avatar is accepted", table.concat(avatar_open.report.errors, "; "))
expect_has(avatar_open.controller(), "profileHeader.avatarAction = ^{ [weakSelf.bridge avatarTapped]; [weakSelf refreshScreen]; [weakSelf presentPhotoViewer]; };", "the avatar opens the viewer when no photo button is declared")
expect(not has(avatar_open.controller(), "profileHeader.photoAction"), "no photo button is emitted when onPhotoOpen is left out")
local no_opener = replace(viewer_source, 'onAvatarPress={delegate.avatarTapped} ', '')
no_opener = replace(no_opener, 'onPhotoOpen={delegate.photoOpened} ', '')
local no_opener_report = viewer_check(no_opener)
expect(#no_opener_report.errors == 0 and refused(function () return no_opener_report[2]() end), "a photo viewer with neither an avatar nor a photo button opener is refused by the emitter")
end

do
local clear_report, clear_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" background="clear">'))
expect(#clear_report.errors == 0, "a clear background passes the checker", table.concat(clear_report.errors, "; "))
local clear_controller = clear_emit()["UGVenueController.m"]
expect_has(clear_controller, "screen.background = [UIColor clearColor];", "a clear background is set on the screen")
local created = clear_controller:find("UGTableScreen *screen = [UGTableScreen screenWithTitle:", 1, true)
local painted = clear_controller:find("screen.background = [UIColor clearColor];", 1, true)
expect(created ~= nil and painted ~= nil and painted > created, "the background is set after the fidelity preset built the screen, so the preset does not reset it")
local other_report = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" background="red">'))
expect(#other_report.errors > 0, "a background other than clear is refused by the checker")
local plain_report, plain_emit = check_and_emit(list_text)
expect(#plain_report.errors == 0 and not has(plain_emit()["UGVenueController.m"], "screen.background"), "a screen without a background sets none")
end

do
local width_report, width_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" rebuildsOnWidthChange>'))
expect(#width_report.errors == 0, "a screen that rebuilds on width change passes the checker", table.concat(width_report.errors, "; "))
expect_has(width_emit()["UGVenueController.m"], "screen.rebuildsOnWidthChange = YES;", "a screen that rebuilds on width change sets the flag")
local width_off_report, width_off_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload" rebuildsOnWidthChange={false}>'))
expect(refused(width_off_emit), "a rebuildsOnWidthChange that is not true is refused by the emitter")
local width_plain_report, width_plain_emit = check_and_emit(list_text)
expect(#width_plain_report.errors == 0 and not has(width_plain_emit()["UGVenueController.m"], "rebuildsOnWidthChange"), "a screen without the flag does not set it")
end

local swift_screen = import("generator.screen_swift", {rootdir = path.join(ROOT, "uigen")})
swift_screen.set_swift_types(swift_screen.swift_types({}))
local swift_text = [[
export const contract: ScreenContract = {
  content: {heading: "text", flag: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.heading} tableStyle="grouped" fidelity="settings_grouped_reload">
    <Section>
      <Cell title={{key: "Venue.Title"}} onPress={delegate.open} hiddenWhen={dto.isEditing} />
      <Cell title={{key: "Venue.Title"}} onPress={delegate.open} when={dto.flag} hiddenWhen={dto.isEditing} />
      <TextInput value={dto.heading} placeholder={{key: "Venue.Title"}} onChangeText={delegate.rename} multiline={true} />
    </Section>
  </Screen>
);
]]
local swift_module = reader.parse_module(swift_text, "venue.tsx")
local swift_report = checker.check_module(swift_module, catalog, "venue.tsx")
expect(#swift_report.errors == 0, "a Swift screen with a hidden-while-editing Cell passes the checker", table.concat(swift_report.errors, "; "))
local swift_controller = swift_screen.emit_swift_screen(swift_module, swift_report, "Venue", options)["UGVenueController.swift"]
expect_has(swift_controller, "if !(isEditing) { ", "a Cell is hidden while the table is editing in the Swift target")
expect_has(swift_controller, "if content.flag && !(isEditing) { ", "a Cell with when and hiddenWhen takes both conditions in the Swift target")
local swift_edit_text = replace(swift_text, 'tableStyle="grouped" fidelity="settings_grouped_reload">', 'tableStyle="grouped" fidelity="settings_grouped_reload" editable={true} editableLeft={true} editableEnabled={dto.flag}>')
local swift_edit_module = reader.parse_module(swift_edit_text, "venue.tsx")
local swift_edit_report = checker.check_module(swift_edit_module, catalog, "venue.tsx")
expect(#swift_edit_report.errors == 0, "a Swift screen with an Edit button passes the checker", table.concat(swift_edit_report.errors, "; "))
local swift_edit_controller = swift_screen.emit_swift_screen(swift_edit_module, swift_edit_report, "Venue", options)["UGVenueController.swift"]
expect_has(swift_edit_controller, "screen.editable = true", "a Swift screen is editable")
expect_has(swift_edit_controller, "screen.editableLeft = true", "a Swift screen is editable on the left")
expect_has(swift_edit_controller, "screen.editableDisabled = !(content.flag)", "a Swift Edit button is disabled while the bool field is false")
local swift_alone_module = reader.parse_module(replace(swift_text, 'tableStyle="grouped" fidelity="settings_grouped_reload">', 'tableStyle="grouped" fidelity="settings_grouped_reload" editableEnabled={dto.flag}>'), "venue.tsx")
local swift_alone_report = checker.check_module(swift_alone_module, catalog, "venue.tsx")
expect(refused(function () return swift_screen.emit_swift_screen(swift_alone_module, swift_alone_report, "Venue", options) end), "editableEnabled without editable is refused by the Swift emitter")
local swift_retry_text = replace(swift_text, '<Section>', '<Section onLoadMore={delegate.open} retryWhen={dto.flag}>')
local swift_retry_module = reader.parse_module(swift_retry_text, "venue.tsx")
local swift_retry_report = checker.check_module(swift_retry_module, catalog, "venue.tsx")
expect(#swift_retry_report.errors == 0, "a Swift section with a retry row passes the checker", table.concat(swift_retry_report.errors, "; "))
local swift_retry_controller = swift_screen.emit_swift_screen(swift_retry_module, swift_retry_report, "Venue", options)["UGVenueController.swift"]
expect_has(swift_retry_controller, 'if content.flag { section1.addRow(UGTableRow.linkRow(withIdentifier: "section1_retry", title: UGStr_Common_Retry(), tone: .accent, action:', "a Swift section shows a retry row while the flag is set")
expect_has(swift_retry_controller, ".centred()) }", "a Swift retry row is a centred link row")
local swift_retry_bad_module = reader.parse_module(replace(swift_text, '<Section>', '<Section retryWhen={dto.flag}>'), "venue.tsx")
local swift_retry_bad_report = checker.check_module(swift_retry_bad_module, catalog, "venue.tsx")
expect(#swift_retry_bad_report.errors == 0 and refused(function () return swift_screen.emit_swift_screen(swift_retry_bad_module, swift_retry_bad_report, "Venue", options) end), "a Swift retry row without onLoadMore is refused")
expect_has(swift_controller, "screen.loadFailed = loadFailed", "a Swift screen passes its failed load to the runtime")
expect_has(swift_controller, "screen.loadRetryAction = { [weak self] in self?.loadContent() }", "a Swift screen retries its load from the failure state")
expect_has(swift_controller, "strongSelf.loadErrorText = error?.localizedDescription", "a Swift failed load keeps its error text")
expect_has(swift_controller, ".multiline()", "a multiline text input is a multiline row in the Swift target")
local swift_multiline_module = reader.parse_module(replace(swift_text, 'multiline={true}', 'multiline={false}'), "venue.tsx")
local swift_multiline_report = checker.check_module(swift_multiline_module, catalog, "venue.tsx")
expect(#swift_multiline_report.errors == 0 and refused(function () return swift_screen.emit_swift_screen(swift_multiline_module, swift_multiline_report, "Venue", options) end), "a multiline text input that is not true is refused by the Swift emitter")
local swift_link_text = replace(swift_text, 'onPress={delegate.open} hiddenWhen={dto.isEditing} />', 'accessory="link" tone="muted" align="center" onPress={delegate.open} />')
local swift_link_module = reader.parse_module(swift_link_text, "venue.tsx")
local swift_link_report = checker.check_module(swift_link_module, catalog, "venue.tsx")
expect(#swift_link_report.errors == 0, "a Swift link Cell with a tone and a centred title passes the checker", table.concat(swift_link_report.errors, "; "))
local swift_link_controller = swift_screen.emit_swift_screen(swift_link_module, swift_link_report, "Venue", options)["UGVenueController.swift"]
expect_has(swift_link_controller, "UGTableRow.linkRow(withIdentifier: ", "a Swift link Cell is a link row")
expect_has(swift_link_controller, "tone: .muted", "a Swift link Cell takes its tone")
expect_has(swift_link_controller, ".centred()", "a Swift link Cell takes a centred title")
local swift_align_module = reader.parse_module(replace(swift_text, 'onPress={delegate.open} hiddenWhen={dto.isEditing} />', 'accessory="disclosure" align="center" onPress={delegate.open} />'), "venue.tsx")
local swift_align_report = checker.check_module(swift_align_module, catalog, "venue.tsx")
expect(#swift_align_report.errors == 0 and refused(function () return swift_screen.emit_swift_screen(swift_align_module, swift_align_report, "Venue", options) end), "align on a Cell that is not a link is refused by the Swift emitter")
io.write(string.format("screen self-test: %d checks, %d failures\n", checks, failures))
if failures > 0 then
    raise("screen self-test failed")
end

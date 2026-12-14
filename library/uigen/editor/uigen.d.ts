declare module "uigen" {
  export type TextValue = string | { key: string; args?: Array<{ format: 'text'; source: string }> };
  export type StyleValue = unknown;
  export interface ActionRef { readonly action: string }
  export type EventHandler = (payload: any) => void;
  export type EventObject = { accessory: boolean } | { alert: Record<string, unknown> } | { change: boolean } | { choose: string } | { dismiss: boolean } | { display: boolean } | { endDisplay: boolean } | { focus: boolean } | { longPress: boolean } | { mark: boolean } | { navigate: { to: string; params?: Record<string, unknown>; onResult?: EventHandler }; off?: EventHandler } | { pick: boolean } | { remove: boolean } | { request: { call: EventHandler; onSuccess?: Array<'reload' | 'pop' | 'alert'>; onFailure?: Array<'reload' | 'pop' | 'alert'>; alert?: TextValue; resultTitle?: TextValue; confirm?: { title?: TextValue; message?: TextValue; button: TextValue }; prompt?: { title?: TextValue; message: TextValue; placeholder?: TextValue; button: TextValue; keyboard?: 'text' | 'number'; initial?: string } } } | { select: boolean } | { toggle: boolean };
  export type EventValue = EventHandler | ActionRef | EventObject;
  export type LoadResult<T> = { ok: true; value: T } | { ok: false; error: string };
  export type SaveResult = { ok: true } | { ok: false; error: string };
  export interface CommonProps { style?: StyleValue; when?: boolean; children?: unknown }
  export type ContentType = "bool" | "double" | "int" | "int64" | "object" | "text" | "texts";
  export interface ScreenContract {
    content?: Record<string, ContentType | { list: "item" }>;
    item?: Record<string, ContentType>;
    load?: { bridge: string; failed?: unknown };
    save?: { args?: string[]; bridge: string; failure?: unknown; guard?: unknown; success?: unknown };
    derived?: Record<string, { args?: string[]; bridge: string }>;
    sheets?: Record<string, { args?: string[]; bridge: string }>;
    list?: { access: "dictionary" | "object"; failed?: string; fields: Record<string, { from: string | string[]; via?: string } | { position: true }>; imports?: string[]; items?: string; loading?: string; model: string };
    lists?: Record<string, { access: "dictionary" | "object"; failed?: string; fields: Record<string, { from: string | string[]; via?: string } | { position: true }>; imports?: string[]; items?: string; loading?: string; model: string }>;
    choices?: Record<string, unknown>;
    targets?: Record<string, { class: string; init: string[]; params: string[]; result: { selector: string; args: string[] } }>;
  }
  export interface ActivityIndicatorProps extends CommonProps {
    animating?: boolean;
  }
  export interface AvatarPickerProps extends CommonProps {
    addCaption?: TextValue;
    height?: number;
    image: unknown;
    onPick: EventValue;
    photoCaption?: TextValue;
    placeholder?: "profile" | "generic";
    sources: Record<string, unknown>;
  }
  export interface BarProps extends CommonProps {
    height: number;
  }
  export interface ButtonProps extends CommonProps {
    onPress: EventValue;
    selected?: boolean;
    sheet?: { title: TextValue; options: unknown; onSelect: EventHandler };
    title: TextValue;
  }
  export interface CellProps extends CommonProps {
    accessory?: "none" | "disclosure" | "switch" | "checkmark" | "avatar" | "link" | "choice";
    badge?: number;
    busy?: boolean;
    chatId?: number;
    copy?: boolean;
    current?: number;
    destructive?: boolean;
    detail?: TextValue;
    detailLines?: number;
    detailStyle?: "default" | "system" | "bold17" | "bold15" | "bold14" | "regular15" | "regular12" | "regular16" | "regular24" | "regular28";
    detailTone?: "normal" | "primary" | "muted" | "accent" | "info" | "destructive" | "disabled";
    disclosed?: boolean;
    enabled?: boolean;
    id?: string;
    image?: unknown;
    onAccessoryPress?: EventValue;
    onChoose?: EventValue;
    onDismiss?: EventValue;
    onLongPress?: EventValue;
    onPress?: EventValue;
    onRemove?: EventValue;
    onValueChange?: EventValue;
    options?: ReadonlyArray<Record<string, unknown>>;
    removable?: boolean;
    removeTitle?: TextValue;
    sheetTitle?: TextValue;
    subtitle?: TextValue;
    title: TextValue;
    titleLines?: number;
    titleStyle?: "default" | "system" | "bold17" | "bold15" | "bold14" | "regular15" | "regular12" | "regular16" | "regular24" | "regular28";
    tone?: "normal" | "primary" | "muted" | "accent" | "info" | "destructive" | "disabled";
    trailing?: TextValue;
    userId?: number;
    value?: boolean;
  }
  export interface CheckmarkProps extends CommonProps {
    checked?: boolean;
  }
  export interface ChipsProps extends CommonProps {
    items: unknown;
    onChange: EventValue;
    selected?: number;
  }
  export interface ComponentProps extends CommonProps {
    data: Record<string, unknown>;
    enabled?: boolean;
    height: number;
    id?: string;
    onChange?: EventValue;
    onDisplay?: EventValue;
    onEndDisplay?: EventValue;
    onLongPress?: EventValue;
    onPress?: EventValue;
    onRemove?: EventValue;
    removable?: boolean;
    removeTitle?: TextValue;
  }
  export interface FlatListProps extends CommonProps {
    data: ReadonlyArray<unknown>;
    keyExtractor?: string;
  }
  export interface ImageProps extends CommonProps {
    source?: string;
  }
  export interface MapProps extends CommonProps {
    height?: number;
    latitude?: number;
    longitude?: number;
    onPress?: EventValue;
  }
  export interface PhotoViewerProps extends CommonProps {
    index?: number;
    onLongPress?: EventValue;
    onPageChange?: EventValue;
    onPhotoRequest?: EventValue;
    photos: ReadonlyArray<unknown>;
  }
  export interface PressableProps extends CommonProps {
    disabled?: boolean;
    onLongPress?: EventValue;
    onPress?: EventValue;
  }
  export interface ProfileHeaderProps extends CommonProps {
    badge?: TextValue;
    badgeAnimation?: unknown;
    badgeImage?: unknown;
    badgeTone?: "normal" | "accent" | "danger";
    chat?: boolean;
    chatId?: number;
    detail?: TextValue;
    height?: number;
    onAvatarPress?: EventValue;
    onPhotoOpen?: EventValue;
    onStatusPress?: EventValue;
    ring?: boolean;
    status?: TextValue;
    statusDate?: number;
    title: TextValue;
    userId?: number;
    variant: "user" | "group";
  }
  export interface ScreenProps extends CommonProps {
    bottomButton?: Record<string, unknown>;
    closesWithDone?: boolean;
    copied?: TextValue;
    editable?: boolean;
    editableLeft?: boolean;
    emptyState?: Record<string, unknown>;
    fidelity?: TextValue;
    footerHeight?: number;
    indexTitles?: unknown;
    leftItem?: Record<string, unknown>;
    leftItems?: ReadonlyArray<Record<string, unknown>>;
    onRefresh?: EventValue;
    plainWhen?: boolean;
    revealsChecked?: boolean;
    rightItem?: Record<string, unknown>;
    rightItems?: ReadonlyArray<Record<string, unknown>>;
    tableHeader?: Record<string, unknown>;
    tableStyle?: "grouped" | "plain";
    title: TextValue;
  }
  export interface ScrollViewProps extends CommonProps {
  }
  export interface SearchBarProps extends CommonProps {
    onChangeText: EventValue;
    onSubmit?: EventValue;
    placeholder?: TextValue;
    status?: TextValue;
  }
  export interface SectionProps extends CommonProps {
    editingHeaderGap?: number;
    footer?: TextValue;
    footerPositive?: boolean;
    hasMore?: boolean;
    header?: TextValue;
    headerSlot?: Record<string, unknown>;
    id?: string;
    onFooterLink?: EventValue;
    onLoadMore?: EventValue;
    onRemove?: EventValue;
    onReorder?: EventValue;
    removeTitle?: TextValue;
    richFooter?: unknown;
    status?: { loading?: TextValue; failed?: TextValue; empty?: TextValue; loadingWhen?: boolean; failedWhen?: boolean };
    untitledFooter?: number;
    untitledHeader?: number;
  }
  export interface SectionListProps extends CommonProps {
    data: ReadonlyArray<unknown>;
    hasMore?: boolean;
    headerSlot?: Record<string, unknown>;
    keyExtractor?: string;
    onLoadMore?: EventValue;
    sectionExtractor: string;
  }
  export interface SegmentedProps extends CommonProps {
    background?: "plate" | "list" | "scope";
    divided?: boolean;
    edge?: "top" | "bottom";
    inset?: number;
    items: unknown;
    onChange: EventValue;
    placement: "top" | "header" | "bar";
    selected: number;
    shownAbove?: number;
    style: "buttonGroup" | "scopePlates" | "pillTabs";
    touch: "up" | "down";
  }
  export interface StatusBarProps extends CommonProps {
    barStyle?: "default" | "light-content" | "dark-content";
  }
  export interface SwitchProps extends CommonProps {
    onValueChange?: EventValue;
    value?: boolean;
  }
  export interface TextProps extends CommonProps {
    numberOfLines?: number;
  }
  export interface TextInputProps extends CommonProps {
    capitalization?: "none" | "words" | "sentences" | "all";
    debounce?: number;
    disabled?: boolean;
    email?: boolean;
    exact?: boolean;
    fill?: boolean;
    focus?: boolean;
    id?: string;
    marked?: boolean;
    maxLength?: number;
    multiline?: boolean;
    numeric?: boolean;
    onBlur?: EventValue;
    onChangeText?: EventValue;
    onDebounce?: EventValue;
    onFocus?: EventValue;
    onMark?: EventValue;
    onPress?: EventValue;
    onRemove?: EventValue;
    onSubmit?: EventValue;
    placeholder?: TextValue;
    prefill?: TextValue;
    prefix?: TextValue;
    removable?: boolean;
    removeControl?: boolean;
    removeTitle?: TextValue;
    returns?: "next" | "done";
    sanitize?: "username" | "phone";
    secure?: boolean;
    textStyle?: "default" | "system" | "bold17" | "bold15" | "bold14" | "regular15" | "regular12" | "regular16" | "regular24" | "regular28";
    title?: TextValue;
    titleColumn?: boolean;
    tone?: "normal" | "primary" | "muted" | "accent" | "info" | "destructive" | "disabled";
    value?: TextValue;
  }
  export interface ViewProps extends CommonProps {
  }
  export const ActivityIndicator: (props: ActivityIndicatorProps) => JSX.Element;
  export const AvatarPicker: (props: AvatarPickerProps) => JSX.Element;
  export const Bar: (props: BarProps) => JSX.Element;
  export const Button: (props: ButtonProps) => JSX.Element;
  export const Cell: (props: CellProps) => JSX.Element;
  export const Checkmark: (props: CheckmarkProps) => JSX.Element;
  export const Chips: (props: ChipsProps) => JSX.Element;
  export const Component: (props: ComponentProps) => JSX.Element;
  export const FlatList: (props: FlatListProps) => JSX.Element;
  export const Image: (props: ImageProps) => JSX.Element;
  export const Map: (props: MapProps) => JSX.Element;
  export const PhotoViewer: (props: PhotoViewerProps) => JSX.Element;
  export const Pressable: (props: PressableProps) => JSX.Element;
  export const ProfileHeader: (props: ProfileHeaderProps) => JSX.Element;
  export const Screen: (props: ScreenProps) => JSX.Element;
  export const ScrollView: (props: ScrollViewProps) => JSX.Element;
  export const SearchBar: (props: SearchBarProps) => JSX.Element;
  export const Section: (props: SectionProps) => JSX.Element;
  export const SectionList: (props: SectionListProps) => JSX.Element;
  export const Segmented: (props: SegmentedProps) => JSX.Element;
  export const StatusBar: (props: StatusBarProps) => JSX.Element;
  export const Switch: (props: SwitchProps) => JSX.Element;
  export const Text: (props: TextProps) => JSX.Element;
  export const TextInput: (props: TextInputProps) => JSX.Element;
  export const View: (props: ViewProps) => JSX.Element;
  export namespace JSX {
    export interface Element {}
    export interface IntrinsicElements {
      ActivityIndicator: ActivityIndicatorProps;
      AvatarPicker: AvatarPickerProps;
      Bar: BarProps;
      Button: ButtonProps;
      Cell: CellProps;
      Checkmark: CheckmarkProps;
      Chips: ChipsProps;
      Component: ComponentProps;
      FlatList: FlatListProps;
      Image: ImageProps;
      Map: MapProps;
      PhotoViewer: PhotoViewerProps;
      Pressable: PressableProps;
      ProfileHeader: ProfileHeaderProps;
      Screen: ScreenProps;
      ScrollView: ScrollViewProps;
      SearchBar: SearchBarProps;
      Section: SectionProps;
      SectionList: SectionListProps;
      Segmented: SegmentedProps;
      StatusBar: StatusBarProps;
      Switch: SwitchProps;
      Text: TextProps;
      TextInput: TextInputProps;
      View: ViewProps;
    }
  }
}
declare module "uigen/jsx-runtime" { export { JSX } from "uigen"; }
declare const dto: Record<string, any>;
declare const item: Record<string, any>;
declare const delegate: Record<string, (...args: any[]) => void>;
declare const actions: Record<string, import("uigen").ActionRef>;
declare const styles: Record<string, import("uigen").StyleValue>;
declare const tokens: Record<string, any>;

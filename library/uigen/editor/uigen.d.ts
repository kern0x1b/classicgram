declare module "uigen" {
  export type TextValue = string | { key: string };
  export type StyleValue = unknown;
  export interface ActionRef { readonly action: string }
  export type EventHandler = (payload: any) => void;
  export type EventObject = { alert: Record<string, unknown> } | { choose: string } | { navigate: { to: string; params?: Record<string, unknown>; onResult?: EventHandler }; off?: EventHandler } | { pick: boolean } | { select: boolean };
  export type EventValue = EventHandler | ActionRef | EventObject;
  export type LoadResult<T> = { ok: true; value: T } | { ok: false; error: string };
  export type SaveResult = { ok: true } | { ok: false; error: string };
  export interface CommonProps { style?: StyleValue; when?: boolean; children?: unknown }
  export type ContentType = "bool" | "double" | "int" | "int64" | "object" | "text";
  export interface ScreenContract {
    content?: Record<string, ContentType | { list: "item" }>;
    item?: Record<string, ContentType>;
    load?: { bridge: string; failed?: unknown };
    save?: { args?: string[]; bridge: string; failure?: unknown; guard?: unknown; success?: unknown };
    derived?: Record<string, { args?: string[]; bridge: string }>;
    choices?: Record<string, unknown>;
    targets?: Record<string, { class: string; init: string[]; params: string[]; result: { selector: string; args: string[] } }>;
  }
  export interface ActivityIndicatorProps extends CommonProps {
    animating?: boolean;
  }
  export interface CellProps extends CommonProps {
    accessory?: "none" | "disclosure" | "switch" | "checkmark" | "avatar";
    chatId?: number;
    destructive?: boolean;
    detail?: TextValue;
    onPress?: EventValue;
    onValueChange?: EventValue;
    subtitle?: TextValue;
    title: TextValue;
    titleStyle?: "bold17";
    userId?: number;
    value?: boolean;
  }
  export interface CheckmarkProps extends CommonProps {
    checked?: boolean;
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
  export interface PressableProps extends CommonProps {
    disabled?: boolean;
    onLongPress?: EventValue;
    onPress?: EventValue;
  }
  export interface ScreenProps extends CommonProps {
    fidelity?: TextValue;
    leftItem?: Record<string, unknown>;
    revealsChecked?: boolean;
    rightItem?: Record<string, unknown>;
    tableStyle?: "grouped" | "plain";
    title: TextValue;
  }
  export interface ScrollViewProps extends CommonProps {
  }
  export interface SectionProps extends CommonProps {
    footer?: TextValue;
    header?: TextValue;
    status?: { loading?: TextValue; failed?: TextValue; empty?: TextValue };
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
    fill?: boolean;
    maxLength?: number;
    multiline?: boolean;
    onChangeText?: EventValue;
    placeholder?: TextValue;
    returns?: "next" | "done";
    value?: TextValue;
  }
  export interface ViewProps extends CommonProps {
  }
  export const ActivityIndicator: (props: ActivityIndicatorProps) => JSX.Element;
  export const Cell: (props: CellProps) => JSX.Element;
  export const Checkmark: (props: CheckmarkProps) => JSX.Element;
  export const FlatList: (props: FlatListProps) => JSX.Element;
  export const Image: (props: ImageProps) => JSX.Element;
  export const Map: (props: MapProps) => JSX.Element;
  export const Pressable: (props: PressableProps) => JSX.Element;
  export const Screen: (props: ScreenProps) => JSX.Element;
  export const ScrollView: (props: ScrollViewProps) => JSX.Element;
  export const Section: (props: SectionProps) => JSX.Element;
  export const StatusBar: (props: StatusBarProps) => JSX.Element;
  export const Switch: (props: SwitchProps) => JSX.Element;
  export const Text: (props: TextProps) => JSX.Element;
  export const TextInput: (props: TextInputProps) => JSX.Element;
  export const View: (props: ViewProps) => JSX.Element;
  export namespace JSX {
    export interface Element {}
    export interface IntrinsicElements {
      ActivityIndicator: ActivityIndicatorProps;
      Cell: CellProps;
      Checkmark: CheckmarkProps;
      FlatList: FlatListProps;
      Image: ImageProps;
      Map: MapProps;
      Pressable: PressableProps;
      Screen: ScreenProps;
      ScrollView: ScrollViewProps;
      Section: SectionProps;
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

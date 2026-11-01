import type { ScreenBinding } from "uibind";

export const binding: ScreenBinding = {
  state: {closeIds: "int64[]"},
  converters: {
    TGCloseFriendRows: {header: "src/Screens/Settings/TGCloseFriendsRows.h", in: ["User[]", "User[]"], out: ["row[]"]},
    TGCloseFriendUserIds: {header: "src/Screens/Settings/TGCloseFriendsRows.h", in: ["row[]", "int64[]"], out: ["int64[]"]},
  },
  methods: {
    loadWithCompletion: {
      steps: [
        {call: "getContacts", id: "contacts", input: {}},
        {each: "contacts.userIds", call: "getUser", id: "contact", input: {userId: "element"}, cache: "cachedUser"},
        {call: "getCloseFriends", id: "close", input: {}},
        {each: "close.userIds", call: "getUser", id: "closeUser", input: {userId: "element"}, cache: "cachedUser"},
      ],
      map: [
        {via: "TGCloseFriendRows", from: ["contact", "closeUser"], to: ["content.items"]},
        {from: "close.userIds", to: ["state.closeIds"]},
      ],
    },
    selectItem: {toggle: {list: "content.items", key: "userId", arg: "item", field: "selected"}},
    commit: {
      steps: [{call: "setCloseFriends", id: "ok", input: {userIds: {via: "TGCloseFriendUserIds", from: ["content.items", "state.closeIds"]}}}],
    },
    captionText: {hook: true},
  },
};

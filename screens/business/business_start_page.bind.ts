import type { ScreenBinding } from "uibind";

export const binding: ScreenBinding = {
  session: {userId: "int64"},
  converters: {
    TGBusinessStartPageContentFromPage: {header: "src/TDLibClient/TGBusinessDerivation.h", in: ["BusinessStartPage"], out: ["string", "string", "object"]},
    TGBusinessStartPageInput: {header: "src/TDLibClient/TGBusinessDerivation.h", in: ["string", "string", "object"], out: ["InputBusinessStartPage"]},
  },
  methods: {
    loadWithCompletion: {
      steps: [{call: "getUserFullInfo", id: "full", input: {userId: "session.userId"}}],
      map: [{from: "full.businessInfo.startPage", via: "TGBusinessStartPageContentFromPage",
        to: ["content.titleText", "content.messageText", "content.sticker"]}],
    },
    saveStartPage: {
      steps: [{call: "setBusinessStartPage", id: "ok", input: {startPage: {via: "TGBusinessStartPageInput", from: ["args.titleText", "args.messageText", "args.sticker"]}}}],
    },
    setTitleText: {assign: {"content.titleText": "args.value"}},
    setMessageText: {assign: {"content.messageText": "args.value"}},
    pickedSticker: {assign: {"content.sticker": "args.sticker"}},
    removeSticker: {hook: true},
    hasSticker: {unbound: true},
    stickerText: {unbound: true},
  },
};

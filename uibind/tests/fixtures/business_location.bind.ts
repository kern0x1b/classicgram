import type { ScreenBinding } from "uibind";

export const binding: ScreenBinding = {
  session: {userId: "int64"},
  converters: {
    TGBusinessLocationContentFromLocation: {header: "uibind/tests/fixtures/TGBusinessDerivation.h", in: ["BusinessLocation"], out: ["string", "bool", "double", "double"]},
    TGBusinessLocationInput: {header: "uibind/tests/fixtures/TGBusinessDerivation.h", in: ["string", "double", "double", "bool"], out: ["BusinessLocation"]},
  },
  methods: {
    loadWithCompletion: {
      steps: [{call: "getUserFullInfo", id: "full", input: {userId: "session.userId"}}],
      map: [{from: "full.businessInfo.location", via: "TGBusinessLocationContentFromLocation",
        to: ["content.addressText", "content.hasPoint", "content.latitude", "content.longitude"]}],
    },
    saveAddress: {
      steps: [{call: "setBusinessLocation", id: "ok", input: {location: {via: "TGBusinessLocationInput", from: ["args.addressText", "args.latitude", "args.longitude", "args.hasPoint"]}}}],
    },
    setAddressText: {assign: {"content.addressText": "args.value"}},
    setPointOff: {assign: {"content.hasPoint": false}},
    clearLocation: {assign: {"content.addressText": "", "content.hasPoint": false, "content.latitude": 0, "content.longitude": 0}},
    pickedLocation: {assign: {"content.hasPoint": true, "content.latitude": "args.latitude", "content.longitude": "args.longitude"}},
    deleteRowShownWithAddressText: {hook: true},
  },
};

## What this changes

## Why

## How it was verified

- [ ] `xmake build -P . -y` finishes with its binary checks passing
- [ ] `xmake build -P . -y host-tests && xmake run -P . host-tests` passes
- [ ] Tested on hardware — device and iOS version:

## Interface changes

## Checklist

- [ ] Nothing above the iOS 6 SDK ceiling
- [ ] No hard-coded screen width
- [ ] Tests added or updated
- [ ] No real account's data in code, tests or screenshots

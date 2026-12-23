# Mobile Testing Patterns (Maestro Default + Appium / adb Fallback)

Load this reference **only** when testing Mobile applications (**Android**, **iOS**, **React Native / Expo**, or **Flutter**).

---

## 1. Default Runner: Maestro (YAML Flows)

Maestro is the default mobile E2E engine because it uses readable YAML, handles mobile flakiness automatically without `sleep`, and works across Android, iOS, React Native, and Flutter.

### A. Directory Convention & Verified `appId`
Store flows under `.maestro/`:
- **Android `appId`:** verify `applicationId` in `android/app/build.gradle*` or `package` in `AndroidManifest.xml`.
- **iOS `appId`:** verify `PRODUCT_BUNDLE_IDENTIFIER` / `CFBundleIdentifier`.
- **Expo / React Native:** verify `expo.android.package` / `expo.ios.bundleIdentifier` in `app.json` or `app.config.*`.

### B. Positive Flow Template (`.maestro/login-and-task.yaml`)
Every `id` and `text` below MUST match a real `testID`, `accessibilityLabel`, `Semantics`, `resource-id`, `accessibilityIdentifier`, or visible string read in Step 3:

```yaml
appId: com.example.taskboard
---
- launchApp:
    clearState: true

- assertVisible: "Sign in to TaskBoard"

- tapOn:
    id: "email-input"
- inputText: "demo@example.com"

- tapOn:
    id: "password-input"
- inputText: "correct-password"

- tapOn:
    id: "sign-in-button"

- extendedWaitUntil:
    visible: "Task Board"
    timeout: 10000

- tapOn:
    id: "task-title-input"
- inputText: "Verify mobile selectors"

- tapOn: "Add task"
- assertVisible: "Verify mobile selectors"
```

### C. Negative Flow Template (`.maestro/login-negative.yaml`)
```yaml
appId: com.example.taskboard
---
- launchApp:
    clearState: true

# 1. Empty submission validation
- tapOn:
    id: "sign-in-button"
- assertVisible: "Email and password are required."

# 2. Invalid credentials error state
- tapOn:
    id: "email-input"
- inputText: "demo@example.com"
- tapOn:
    id: "password-input"
- inputText: "wrong-password"
- tapOn:
    id: "sign-in-button"

- assertVisible: "Invalid email or password."
- assertNotVisible: "Task Board"
```

### D. Running Maestro & Capturing Artifacts
```bash
# Check connected Android emulator/device or iOS simulator first
adb devices          # Android
xcrun simctl list    # macOS iOS Simulator

# Run all flows with debug screenshots on failure
maestro test .maestro/ --debug-output blu-result/blupaw/artifacts/
```

---

## 2. Fallback Options When Maestro Is Unavailable

If `maestro` is not installed or the project already uses Appium/WebdriverIO:

### Option A: Appium + WebdriverIO (`wdio`)
Use `~accessibilityId` (`~` prefix maps to RN `testID`/`accessibilityLabel`, iOS `accessibilityIdentifier`, Android `content-desc`):

```ts
describe('Mobile Login Flow', () => {
  it('shows validation error on empty login and succeeds with valid credentials', async () => {
    const signInBtn = await $('~sign-in-button');
    await signInBtn.waitForDisplayed({ timeout: 10_000 });
    await signInBtn.click();

    const errorBanner = await $('~login-error');
    await expect(errorBanner).toBeDisplayed();
    await expect(errorBanner).toHaveText('Email and password are required.');

    await $('~email-input').setValue('demo@example.com');
    await $('~password-input').setValue('correct-password');
    await signInBtn.click();

    await expect($('~tasks-heading')).toBeDisplayed();
  });
});
```

### Option B: `adb` Smoke & UI Hierarchy Inspection (Android Only)
When neither Maestro nor Appium is installed, you can verify launch and UI tree state on a connected Android device/emulator via `adb` (never claim full E2E coverage from smoke checks alone):

```bash
# 1. Verify device is online
adb devices

# 2. Launch main activity
adb shell am start -n com.example.taskboard/.MainActivity

# 3. Dump visible accessibility / resource-id hierarchy
adb shell uiautomator dump /sdcard/window_dump.xml
adb pull /sdcard/window_dump.xml .maestro/window_dump.xml

# 4. Capture screenshot for evidence
adb exec-out screencap -p > .maestro/screen.png
```

---

## 3. Mobile Anti-Flaky & Honest Reporting Rules

- **Never use fixed delays** (`wait: 3000` or `browser.pause`); use `extendedWaitUntil`, `assertVisible`, or `waitForDisplayed({ timeout })`.
- **Always reset state** with `clearState: true` (Maestro) or `noReset: false` (Appium) between independent flows.
- **Dismiss software keyboards** only when needed (`hideKeyboard` in Maestro) before tapping lower buttons.
- **Honest Reporting:** If no Android emulator (`adb devices` empty), no iOS Simulator, no built `.apk`/`.app`, or no `maestro`/`appium` CLI is present, **do not claim tests passed**—report the exact missing prerequisite and provide the ready-to-run flow files.

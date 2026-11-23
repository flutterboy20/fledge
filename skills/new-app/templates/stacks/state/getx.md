---
paths:
  - "lib/**/controllers/**"
  - "lib/**/bindings/**"
  - "lib/**/view/**"
  - "test/**/controllers/**"
  - "test/**/view/**"
---
<!-- fledge:pack state/getx -->

# State management (GetX)

## Shape
- One `GetxController` per screen concern. Reactive fields (`.obs`) are private and exposed read-only; change them only through controller methods.
- Async flows: one status field (`Rx<Status>` or a sealed state) plus the data, not several loose `RxBool`s.
- Controllers and repositories are registered in a `Bindings` class for the route (`Get.lazyPut`), never with `Get.put` inside a widget's `build` (hook-checked in view folders).
- Controllers receive repositories through the constructor (the binding passes `Get.find()`), so tests can pass mocks.

## Rules
- No `BuildContext` or widgets inside controllers. Navigation and snackbars belong to the UI; when the app already navigates from controllers with `Get.toNamed`, keep that in one place per controller and follow the existing pattern.
- Each public method logs with `appLog('[XController.method] ...')` on start and on its failure branch.
- Clean up workers and subscriptions in `onClose`.

## Reading state in the UI
Wrap, don't assign: rebuild the smallest subtree that needs the value.
- `Obx(() => ...)` around the smallest widget that reads an `.obs` value, the default choice. Not around a whole page.
- `GetBuilder<XController>` with an `id` only for non-reactive controllers that call `update([id])`.
- Get the controller once (`GetView<XController>` gives `controller`, or `Get.find` in the page), not inside every `Obx`.
- Side effects: `ever` / `once` workers in the controller, or a listener the view sets up once, not in `build`.
```dart
Obx(
  () => FilledButton(
    key: const Key('login_submit'),
    onPressed: controller.isLoading ? null : controller.submit,
    child: Text(context.l10n.loginSubmit),
  ),
)
```

## Errors
- Every async public method has a try/catch around its body (`catch (e, s)`): set the failure status and `reportError` when unexpected. An error that escapes leaves the screen stuck on loading.
- Repository results (`Result`, or the app's equivalent) are handled with `switch`.

## Tests
- Controllers: unit tests that construct the controller with `mocktail` mocks, call `onInit()` if it loads data, and assert the status after each method. `Get.reset()` in `tearDown`.
- Widget: `Get.put<XController>(fakeOrMock)` before pumping (inside `GetMaterialApp` if the app uses it); assert each status renders; verify taps call the right method.

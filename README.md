# kipsy

A new Flutter project.
# Kipsy

## Authentication

`AuthService` wraps Firebase Authentication for email/password and Google
sign-in. Initialize Firebase with the project's platform options before creating
the service, and enable both providers in the Firebase console. Google sign-in
also requires the platform-specific OAuth configuration. The service is
independent of the local Drift database, so signing out does not affect locally
stored items.

`ProfileService` stores handles as documents in the Firestore `profiles`
collection, keyed by the lowercase username without its `@` prefix. Each
document contains `username` and the authenticated `userId`; configure Firestore
security rules to enforce ownership on writes.

## Receiving shared content

The app listens for shared text, URLs, and images at startup and while running.
Android intent filters and the Runner iOS URL-scheme and `AppGroupId` entries
are configured in the platform manifests.

To enable iOS sharing, create a **Share Extension** target in Xcode. Use the
same registered App Group for Runner and the extension, and set
`CUSTOM_GROUP_ID` to that value in both targets' build settings and
entitlements. Add the `receive-sharing-intent` Swift package product to the
extension target and use a `ShareViewController.swift` containing:

```swift
import receive_sharing_intent

class ShareViewController: RSIShareViewController {}
```

The extension's `Info.plist` needs the App Group and share activation rules:

```xml
<key>AppGroupId</key>
<string>$(CUSTOM_GROUP_ID)</string>
<key>NSExtension</key>
<dict>
    <key>NSExtensionAttributes</key>
    <dict>
        <key>PHSupportedMediaTypes</key>
        <array><string>Image</string></array>
        <key>NSExtensionActivationRule</key>
        <dict>
            <key>NSExtensionActivationSupportsText</key>
            <true/>
            <key>NSExtensionActivationSupportsWebURLWithMaxCount</key>
            <integer>1</integer>
            <key>NSExtensionActivationSupportsImageWithMaxCount</key>
            <integer>100</integer>
        </dict>
    </dict>
    <key>NSExtensionMainStoryboard</key>
    <string>MainInterface</string>
    <key>NSExtensionPointIdentifier</key>
    <string>com.apple.share-services</string>
</dict>
```

In the extension target's `Info.plist`, also set `NSExtensionPrincipalClass` to
`$(PRODUCT_MODULE_NAME).ShareViewController`. Add the App Groups capability to
both targets, embed the extension in Runner, and ensure the extension target
uses the same iOS deployment target as Runner.

## Scanning screenshots

`ScreenshotScannerService` requests image-library access at runtime and returns
newest-first pages from the device's Screenshots album, excluding paths already
saved in the local vault. Android media permissions and the iOS
`NSPhotoLibraryUsageDescription` entry are declared in the platform manifests.

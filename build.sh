xcodebuild -project NetworkMonitor.xcodeproj -scheme NetworkMonitorMac -configuration Release -destination 'platform=macOS' -derivedDataPath build/release build
ditto -c -k --keepParent build/release/Build/Products/Release/NetworkMonitorMac.app build/NetworkMonitor-mac.zip

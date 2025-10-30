# Changelog

All notable changes to the Xapner QZ Tray Print Bridge Mobile project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-01-XX

### Added
- Initial release of Xapner QZ Tray Print Bridge Mobile
- Full QZ Tray WebSocket protocol implementation
- Multi-port WebSocket server support (WS and WSS)
- Printer discovery for Bluetooth, WiFi, and network printers
- Print execution support for Raw, PDF, HTML, and Image formats
- Background service support for Android and iOS
- Certificate management with auto-approval
- Real-time activity logging
- Settings screen for port configuration and certificate management
- Cross-platform support for Android and iOS

### Features
- WebSocket server on ports 8182-8485 (WS) and 8181-8484 (WSS)
- QZ Tray protocol method handlers for printers, serial ports, USB, HID, files, and networking
- State management using Provider pattern
- Background service with foreground notification
- Settings persistence using SharedPreferences

### Technical Details
- Flutter SDK >=3.0.0
- Dart SDK >=3.0.0
- Android minSdk: 24
- iOS minimum: 12.0

### Known Limitations
- Native platform channel implementations for raw printing, serial ports, USB, and HID are not yet implemented
- USB/HID streaming features are not implemented
- File system watching is not supported on mobile platforms


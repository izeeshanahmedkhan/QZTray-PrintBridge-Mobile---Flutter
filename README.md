# Xapner QZ Tray Print Bridge Mobile - Flutter

A Flutter mobile application by **Xapner** that implements the QZ Tray WebSocket protocol, enabling browser-based printing from mobile devices. This app acts as a bridge between web applications and mobile printers, supporting Bluetooth, WiFi, USB, and network printers.

![Flutter](https://img.shields.io/badge/Flutter-3.0+-02569B?logo=flutter)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)
![License](https://img.shields.io/badge/License-MIT-green)

## 📱 Overview

QZ Tray Print Bridge Mobile allows web applications to print directly to mobile-connected printers using the same protocol as QZ Tray desktop application. The app runs a WebSocket server that browsers can connect to, enabling seamless printing from web apps to mobile printers.

### Key Features

- ✅ **Full QZ Tray Protocol Compatibility** - Implements the complete QZ Tray 2.x WebSocket protocol by Xapner
- ✅ **Multi-Port WebSocket Server** - Supports WS (8182-8485) and WSS (8181-8484) ports
- ✅ **Printer Discovery** - Automatic discovery of Bluetooth, WiFi, and network printers
- ✅ **Multiple Print Formats** - Supports Raw, PDF, HTML, and Image printing
- ✅ **Background Service** - Continues running in background with foreground notification
- ✅ **Cross-Platform** - Works on both Android and iOS
- ✅ **Secure Connections** - TLS/SSL support with certificate management
- ✅ **Real-time Activity Log** - Monitor connections and print jobs
- ✅ **Settings Management** - Configure ports, auto-start, and certificates

## 🚀 Getting Started

### Prerequisites

- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Android Studio (for Android development)
- Xcode (for iOS development, macOS only)
- Android device/emulator or iOS device/simulator

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/izeeshanahmedkhan/QZTray-PrintBridge-Mobile---Flutter.git
   cd QZTray-PrintBridge-Mobile---Flutter
   ```

2. **Get dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   # For Android
   flutter run
   
   # For iOS
   flutter run -d ios
   ```

   Or use the provided build script:
   ```powershell
   .\build_flutter_app.ps1
   ```

## 📋 Requirements

### Android
- Minimum SDK: 24 (Android 7.0)
- Target SDK: Latest stable
- Permissions:
  - Internet
  - Bluetooth
  - Bluetooth Admin
  - Location (for Bluetooth scanning)
  - USB Host (for USB printer support)

### iOS
- Minimum iOS: 12.0
- Permissions:
  - Bluetooth permissions configured in Info.plist

## 🏗️ Architecture

### Project Structure

```
lib/
├── main.dart                 # App entry point & home screen
├── models/
│   ├── printer_info.dart    # Printer information model
│   └── qz_message.dart      # QZ protocol message models
├── providers/
│   └── qz_server_provider.dart  # Server state management
├── screens/
│   └── settings_screen.dart     # Settings UI
├── services/
│   ├── qz_websocket_server.dart      # WebSocket server
│   ├── qz_message_handler.dart       # Message routing
│   ├── qz_message_processor.dart     # Protocol method handlers
│   ├── qz_print_executor.dart        # Print execution
│   ├── qz_printer_discovery.dart     # Printer discovery
│   ├── qz_background_service.dart    # Background service
│   ├── qz_certificate_manager.dart   # Certificate handling
│   └── ... (other services)
└── utils/
    └── qz_constants.dart     # Protocol constants
```

## 🔌 Protocol Support

### Supported Methods

#### Printer Methods
- `printers.getDefault` - Get default printer
- `printers.find` - Find printers by name
- `printers.detail` - Get printer details
- `printers.startListening` - Start printer status monitoring
- `printers.stopListening` - Stop printer monitoring
- `printers.getStatus` - Get printer status
- `printers.clearQueue` - Clear print queue
- `print` - Execute print job (Raw, PDF, HTML, Image)

#### Serial Port Methods (Android onlyois)
- `serial.findPorts` - List serial ports
- `serial.openPort` - Open serial port
- `serial.sendData` - Send data to serial port
- `serial.closePort` - Close serial port

#### USB Methods (Android only)
- `usb.listDevices` - List USB devices
- `usb.claimDevice` - Claim USB device
- `usb.sendData` / `usb.readData` - USB communication
- `usb.releaseDevice` - Release USB device

#### HID Methods (Android only)
- `hid.listDevices` - List HID devices
- `hid.claimDevice` - Claim HID device
- `hid.sendData` / `hid.readData` - HID communication
- `hid.sendFeatureReport` / `hid.getFeatureReport` - HID feature reports

#### File Methods
- `file.list` - List files (sandboxed)
- `file.read` / `file.write` - File operations
- `file.remove` - Delete files

#### Networking Methods
- `networking.device` - Get network device info
- `networking.devices` - List network devices
- `networking.hostname` - Get hostname

## 🔧 Configuration

### WebSocket Ports

Default ports (configurable in Settings):
- **WS (Insecure):** 8182, 8283, 8384, 8485
- **WSS (Secure):** 8181, 8282, 8383, 8484 (requires TLS certificates)

### Settings

Access settings from the app:
- Enable/disable specific ports
- Auto-start server on app launch
- Certificate management
- View app version and information

## 📖 Usage

### Starting the Server

1. Launch the app
2. Tap "Start Server" on the home screen
3. Note the IP address displayed
4. Use this IP address in your web application to connect

### Connecting from Web Application

```javascript
// Connect to WebSocket server
const ws = new WebSocket('ws://YOUR_DEVICE_IP:8182');

ws.onopen = function() {
    // Send certificate (required for first connection)
    ws.send(JSON.stringify({
        certificate: 'YOUR_CERTIFICATE_PEM'
    }));
    
    // Find printers
    ws.send(JSON.stringify({
        call: 'printers.find',
        uid: 'unique-id-1',
        params: {}
    }));
};

ws.onmessage = function(event) {
    const response = JSON.parse(event.data);
    console.log('Response:', response);
};

// Print example
function print(printerName, data) {
    ws.send(JSON.stringify({
        call: 'print',
        uid: 'unique-id-2',
        params: {
            printer: { name: printerName },
            data: [
                {
                    type: 'pdf',
                    format: 'base64',
                    data: data
                }
            ]
        }
    }));
}
```

## 🔐 Security

- **Certificate Management**: All certificates are auto-approved on mobile (no user dialogs)
- **TLS Support**: Secure WebSocket connections (WSS) supported with certificates
- **File Sandboxing**: File operations restricted to app documents directory
- **Path Validation**: Directory traversal attacks prevented

## 📱 Platform Limitations

### Android
- Full support for all features
- Serial port, USB, and HID access available
- Background service with foreground notification

### iOS
- Bluetooth and network printing supported
- Serial port, USB, and HID not available (iOS restrictions)
- Background service supported

## 🛠️ Development

### Building

```bash
# Debug build
flutter build apk --debug    # Android
flutter build ios --debug    # iOS

# Release build
flutter build apk --release  # Android
flutter build ios --release  # iOS
```

### Testing

Currently, comprehensive testing is not implemented. Future improvements should include:
- Unit tests for message processing
- Integration tests for WebSocket server
- Platform channel tests

## 📝 Known Limitations

### Missing Native Implementations
- Raw print service platform channel (requires Android/iOS native code)
- Serial port service platform channel (Android)
- USB service platform channel (Android)
- HID service platform channel (Android)

These services are implemented in Dart but require native platform channel implementations to function.

### Incomplete Features
- USB/HID streaming (`openStream` methods)
- File system watching (not supported on mobile)
- Advanced printer status monitoring

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Areas for Contribution
- Native platform channel implementations
- Additional printer protocol support
- Improved error handling
- Unit and integration tests
- Documentation improvements

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙏 Acknowledgments

 Suravantage of the QZ Tray protocol
- Flutter team for the amazing framework
- All contributors and users of this project

## 📧 Support

For issues, questions, or contributions, please open an issue on GitHub:
[GitHub Issues](https://github.com/izeeshanahmedkhan/QZTray-PrintBridge-Mobile---Flutter/issues)

## 🔗 Related Projects

- [QZ Tray Desktop](https://qz.io/) - Original QZ Tray desktop application
- [QZ Tray Documentation](https://qz.io/docs/) - Official QZ Tray documentation

---

**Made with ❤️ by Xapner using Flutter**

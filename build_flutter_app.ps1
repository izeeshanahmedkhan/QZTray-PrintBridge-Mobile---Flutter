# Build and Run Flutter Mobile App Script
# Run this script from PowerShell in the project root directory

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Xapner QZ Tray Mobile App - Build Script" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Check if Flutter is installed
Write-Host "Checking Flutter installation..." -ForegroundColor Yellow
try {
    $flutterVersion = flutter --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Flutter is not installed or not in PATH!" -ForegroundColor Red
        Write-Host ""
        Write-Host "Please install Flutter from: https://flutter.dev/docs/get-started/install" -ForegroundColor Yellow
        Write-Host "Then add Flutter bin directory to your system PATH" -ForegroundColor Yellow
        exit 1
    }
    Write-Host "Flutter is installed!" -ForegroundColor Green
} catch {
    Write-Host "ERROR: Flutter is not installed or not in PATH!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Flutter from: https://flutter.dev/docs/get-started/install" -ForegroundColor Yellow
    Write-Host "Then add Flutter bin directory to your system PATH" -ForegroundColor Yellow
    exit 1
}

# Check if we're in the Flutter app root directory
if (-not (Test-Path "pubspec.yaml")) {
    Write-Host "ERROR: pubspec.yaml not found. Make sure you're in the Flutter app root directory." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Using current directory as Flutter app root..." -ForegroundColor Yellow

# Get dependencies
Write-Host ""
Write-Host "Getting Flutter dependencies..." -ForegroundColor Yellow
flutter pub get
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to get dependencies!" -ForegroundColor Red
    exit 1
}
Write-Host "Dependencies installed!" -ForegroundColor Green

# Check for connected devices
Write-Host ""
Write-Host "Checking for connected devices..." -ForegroundColor Yellow
flutter devices
Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Build Options:" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Run on connected device/emulator:" -ForegroundColor White
Write-Host "   flutter run" -ForegroundColor Gray
Write-Host ""
Write-Host "2. Build APK for manual installation:" -ForegroundColor White
Write-Host "   flutter build apk --release" -ForegroundColor Gray
Write-Host "   APK location: build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Build and install on connected device:" -ForegroundColor White
Write-Host "   flutter install" -ForegroundColor Gray
Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Choose an option above, or press Ctrl+C to exit." -ForegroundColor Yellow
Write-Host ""

# Ask user what to do
$choice = Read-Host "Enter your choice (1, 2, or 3, or just press Enter to run 'flutter run')"

switch ($choice) {
    "1" {
        Write-Host ""
        Write-Host "Running app on connected device..." -ForegroundColor Yellow
        flutter run
    }
    "2" {
        Write-Host ""
        Write-Host "Building release APK..." -ForegroundColor Yellow
        flutter build apk --release
        if ($LASTEXITCODE -eq 0) {
            Write-Host ""
            Write-Host "APK built successfully!" -ForegroundColor Green
            Write-Host "Location: build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Cyan
        }
    }
    "3" {
        Write-Host ""
        Write-Host "Installing on connected device..." -ForegroundColor Yellow
        flutter install
    }
    default {
        Write-Host ""
        Write-Host "Running app on connected device..." -ForegroundColor Yellow
        flutter run
    }
}





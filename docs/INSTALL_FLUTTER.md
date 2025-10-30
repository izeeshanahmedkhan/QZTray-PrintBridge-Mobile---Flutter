# Install Flutter on Windows

## Method 1: Download ZIP (Easiest)

1. **Download Flutter SDK:**
   - Go to: https://docs.flutter.dev/get-started/install/windows
   - Click "Download Flutter SDK"
   - Download the ZIP file (stable channel)

2. **Extract:**
   - Extract ZIP to `C:\src\flutter` (or any folder, NO SPACES in path)
   - Do NOT extract to `C:\Program Files\` (has spaces)

3. **Add to PATH:**
   - Press Win + X → System → Advanced System Settings
   - Click "Environment Variables"
   - Under "User variables", find "Path" → Edit
   - Click "New" → Add: `C:\src\flutter\bin`
   - Click OK on all windows

4. **Restart PowerShell/Terminal**

5. **Verify:**
   ```powershell
   flutter doctor
   ```

## Method 2: Using Git (If you have Git installed)

```powershell
# Navigate to where you want Flutter
cd C:\src
# Or create folder: mkdir C:\src

# Clone Flutter repository
git clone https://github.com/flutter/flutter.git -b stable

# Add to PATH (same as Method 1, step 3)
# Add: C:\src\flutter\bin to PATH

# Restart terminal and verify
flutter doctor
```

## After Installation:

Run `flutter doctor` - it will show what else is needed:
- Android toolchain (if missing, install Android Studio)
- VS Code (optional)
- Chrome (optional, for web testing)




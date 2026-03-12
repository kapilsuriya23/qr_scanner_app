# QR Code Generator & Scanner App

A simple and powerful **Flutter application** that allows users to **generate QR codes and scan QR/barcodes instantly** using their mobile device. The app also stores **scan history** so users can view previously scanned codes anytime.

This project is built using **Flutter** and **Dart**, and it demonstrates camera integration, QR generation, and local data storage in a mobile application.

---

## 🚀 Features

* Generate QR codes from text or URLs
* Scan QR codes and barcodes using the device camera
* Instant display of scan results
* Scan history storage
* Clean and user-friendly UI
* Lightweight and fast performance

---

## 🛠 Tech Stack

* **Framework:** Flutter
* **Language:** Dart
* **State Management:** Provider

---

## 📦 Dependencies

The following Flutter packages are used in this project:

```
qr_flutter: ^4.1.0
mobile_scanner: ^3.5.2
provider: ^6.1.2
shared_preferences: ^2.2.2
cupertino_icons: ^1.0.8
```

### Package Usage

**qr_flutter**
Used to generate QR codes from user input.

**mobile_scanner**
Used to scan QR codes and barcodes using the device camera.

**provider**
Used for state management across the application.

**shared_preferences**
Used to store scan history locally on the device.

**cupertino_icons**
Provides iOS-style icons.

---

## 📂 Project Structure

```
## 📂 Project Structure

```
## 📂 Project Structure

```
QR_SCANNER_APP
│
├── android
├── ios
├── linux
├── macos
├── web
├── windows
├── test
│
├── lib
│   │
│   ├── core
│   │   ├── constants
│   │   │   └── app_colors.dart
│   │   │
│   │   └── utils
│   │       └── image_saver.dart
│   │
│   ├── models
│   │   ├── auth_model.dart
│   │   └── capture_model.dart
│   │
│   ├── providers
│   │   ├── auth_provider.dart
│   │   └── capture_provider.dart
│   │
│   ├── screens
│   │   ├── splash_screen.dart
│   │   ├── login_screen.dart
│   │   ├── register_screen.dart
│   │   ├── forgot_password_screen.dart
│   │   ├── home_screen.dart
│   │   └── scanner_screen.dart
│   │
│   ├── services
│   │   ├── auth_service.dart
│   │   ├── camera_service.dart
│   │   ├── qr_scanner_service.dart
│   │   └── storage_service.dart
│   │
│   ├── widgets
│   │   ├── auth_widgets.dart
│   │   ├── capture_counter.dart
│   │   ├── scan_button.dart
│   │   └── scanner_overlay.dart
│   │
│   └── main.dart
│
└── pubspec.yaml
```

```

---

## ⚙️ Installation

1. Clone the repository

```
git clone https://github.com/your-username/qr-scanner-app.git
```

2. Navigate to the project directory

```
cd qr-scanner-app
```

3. Install dependencies

```
flutter pub get
```

4. Run the application

```
flutter run
```


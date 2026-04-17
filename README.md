# 🫁 AsthmaCare — Asthma Management Mobile Application

> **Version 2.5.8** | Built with Flutter & Google Firebase  
> A comprehensive mobile health (mHealth) application designed to help asthma patients manage their condition effectively through real-time symptom tracking, intelligent emergency alerts, medication management, and actionable health insights.

Developed  for the asthma community by Sai Sandeep & Yaswanth Chowdary.

---

## 📋 Table of Contents

- [About the Project](#about-the-project)
- [Key Features](#key-features)
- [Technologies & Libraries Used](#technologies--libraries-used)
- [Application Architecture](#application-architecture)
- [Screen-by-Screen Guide](#screen-by-screen-guide)
- [Intelligent Application Flow](#intelligent-application-flow)
- [Nearby Relief Network](#nearby-relief-network)
- [Build & Deployment](#build--deployment)
- [Project Structure](#project-structure)

---

## 🎯 About the Project

**AsthmaCare** is a production-grade mobile application built to empower asthma patients with professional tools for daily health management. The app provides a holistic approach to pulmonary care by combining symptom tracking, peak flow monitoring, medication management, food safety analysis, breathing assessments, and emergency response systems — all within a single, beautifully designed application.

The application was designed and developed with a focus on:
- **Patient Safety** — Auto-emergency alert system that notifies contacts when critical thresholds are detected.
- **Ease of Use** — Intuitive UI with clear color-coded zones (Green, Yellow, Red) for quick health status identification.
- **Data-Driven Insights** — Comprehensive health reports with downloadable PDF summaries for clinical consultations.
- **Offline-First** — Local SQLite database ensures the app works without constant internet connectivity.
- **Modern Authentication** — Google Sign-In integration alongside traditional email/password and biometric security.
- **Proximity Rescue** — Peer-to-peer network to find nearby help during acute crises.

---

## ✨ Key Features

| Feature | Description |
|:---|:---|
| 🔐 **Dual Authentication** | Email/password + Google Sign-In + **Hardware Biometrics** |
| 🛡️ **Biometric Security** | Native Fingerprint and Face Unlock support for the Medical Vault |
| 🌍 **Live AQI Tracking** | Real-time Air Quality Index based on GPS location and Open-Meteo APIs |
| 🏠 **Smart Dashboard** | Health overview with medication compliance and peak flow zone tracking |
| 📝 **Symptom Tracking** | Detailed logging of 4 symptom types with 7 triggers and 1-10 severity |
| 💊 **Medication Manager** | Track dosages, puff counts, refill dates, and expiry reminders |
| 🫁 **Peak Flow Monitoring** | Automated zone classification (Green/Yellow/Red) based on Personal Best |
| 🍽️ **Food Safety Checker** | Searchable database of 500+ foods with asthma-specific risk levels |
| 🎤 **Breathing Assessment** | Real-time 44.1kHz PCM audio capture with multi-parameter DSP engine |
| 📡 **Nearby Relief Radar** | Peer-to-peer BLE/GPS network to identify nearby rescue inhalers |
| 🆘 **Auto-Emergency System** | 10-second countdown with auto-call and primary contact notification |
| 📊 **Health Reports** | Multi-page PDF reports summarized with symptom and peak flow trend charts |

---

## 🏗️ Application Architecture

### System Overview

```mermaid
graph TD
    A[Patient App] --> B{Local Database}
    A --> C[Voice Analysis Engine]
    A --> D[AQI Service]
    A --> E[Notification Service]
    A --> F[Nearby Relief Radar]
    
    C --> G((DSP Engine))
    D --> H[OpenWeather API]
    E --> I[Local Schedulers]
    F --> J[BLE/GPS Mesh]
    
    B --> K[Symptoms]
    B --> L[Medications]
    B --> M[Peak Flow]
    B --> N[Clinical Team]
```

### Architecture Pattern: **Provider + Service Layer**

The application follows a clean, layered architecture ensuring separation of concerns:

- **UI Layer:** 15 responsive screens built with Material Design 3 and Google Fonts (Inter).
- **State Management:** Provider pattern with `AppState` as a single source of truth.
- **Service Layer:** Dedicated services for Database, Firebase Auth, Notifications, and PDF Reports.
- **Data Layer:** SQLite for relational health data (10 tables) and SharedPreferences for configurations.

---

## 🛠️ Technologies & Libraries Used

### Core Framework & State
- **Flutter 3.x / Dart ^3.11.0:** Core mobile UI framework.
- **Provider ^6.1.1:** Reactive state management.
- **GoRouter ^14.0.0:** Declarative navigation with Shell routes.

### Data & External APIs
- **sqflite ^2.4.2:** Local relational database.
- **firebase_auth ^5.6.0 / google_sign_in ^6.2.2:** Secure authentication.
- **geolocator ^13.0.1 / http ^1.2.1:** Location services and AQI API tracking.

### Utilities & Visuals
- **fl_chart ^0.70.2:** High-performance charting for trend analysis.
- **pdf ^3.11.1 / printing ^5.13.4:** Programmatic clinical report generation.
- **audio_streamer ^4.2.2:** Real-time raw PCM audio streaming.
- **flutter_local_notifications ^18.0.1:** Critical alert system with 7 priority channels.

---

## 📱 Screen-by-Screen Guide

The application features **15 functional screens** designed for a seamless user experience:

### Onboarding & Security
1. **Splash:** Brand identity and initialization sequence.
2. **Onboarding:** Interactive 3-page guide to core features.
3. **Authentication:** Dual-login support with native biometric fallback.
4. **Sign Up:** Comprehensive medical profile creation.
5. **Account Success:** Positive reinforcement for new users.

### Daily Management
6. **Emergency Contact Setup:** Mandatory safety configuration for contacts.
7. **Home Dashboard:** Real-time health metrics, AQI, and medication status.
8. **Symptom Tracker:** Logging engine for symptoms and environmental triggers.
9. **Medication Manager:** Inventory tracking for rescue and controller inhalers.
10. **Peak Flow Monitor:** Numerical tracking with visual 3-zone color coding.

### Specialized Tools
11. **Food Safety Checker:** Search and risk analysis for over 500 food items.
12. **Breathing Assessment:** DSP-powered 10-second respiratory rate analysis.
13. **Emergency Alert:** High-priority 10-second countdown with automated rescue logic.
14. **Health Reports:** Automated generation of multi-page PDF medical reports.
15. **Profile:** Detailed user settings, emergency contacts, and account management.

---

## 🔄 Intelligent Application Flow

AsthmaCare's intelligence lies in its interconnected logic. When a user input (Symptom or Peak Flow) is detected, the app automatically triggers a series of responses:

```mermaid
sequenceDiagram
    participant P as Patient
    participant A as App Interface
    participant S as AppState (Provider)
    participant D as SQLite Database
    participant N as Notification Service

    P->>A: Logs Symptom (Severity 9)
    A->>S: updateSymptom()
    S->>D: INSERT INTO symptoms
    S->>N: Trigger Severity Alert (Max Priority)
    S->>A: Show Red Emergency Overlay
    A->>P: 10s Visual Countdown Starts
    P-->>A: (If no response)
    A->>S: Initiate Auto-Call to Contact
```

---

## 📡 Nearby Relief Network

The **Nearby Relief Network** is a critical peer-to-peer assistance system designed to bridge the gap during acute crises:
1. **Connectivity Check**: Instantaneous assessment of cellular and GPS signal strength.
2. **Proximity Scanning**: Uses Bluetooth Low Energy (BLE) and geofencing to identify rescuers within a 500m radius.
3. **Verified Handshake**: Transmits clinical severity and precise coordinates to verified volunteers.

---

## 🚀 Build & Deployment

The application is optimized for the Android platform (Min SDK 21):
1. **Dependency Sync**: `flutter pub get`.
2. **Asset Generation**: `flutter_launcher_icons` for multi-platform branding.
3. **Code Quality**: `flutter analyze` for static analysis enforcement.
4. **Production Build**: `flutter build apk --release` utilizing Dart AOT compilation and R8 minification.

---

## 📁 Project Structure

```
asthmacare/
├── lib/                              # Dart source code repository
│   ├── models/                       # 10 clinical data models
│   ├── providers/                    # Global state (AppState)
│   ├── screens/                      # UI pages categorized by feature
│   ├── services/                     # Database, Auth, PDF, and DSP logic
│   ├── utils/                        # Theming, Constants, and Food DB
│   └── main.dart                     # App entry point & service init
├── android/                          # Native build configuration
└── assets/                           # High-resolution brand assets
```

---

## 📄 License & Disclaimer

**Disclaimer:** AsthmaCare is a supplementary health tracking tool and is **NOT** a substitute for professional medical advice, diagnosis, or emergency response. In case of life-threatening breathing difficulty, always use the **SOS** button or dial local emergency services (911/108) immediately.

---
                                                             © 2026 AsthmaCare Project 

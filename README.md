# نفس — Nafas 🌬️

**A personalized air quality & respiratory health companion mobile app built with Flutter and SQLite.**  
*تطبيق ذكي لمتابعة جودة الهواء وتأثيرها الشخصي على صحتك بناءً على حالتك الصحية وسجل أعراضك اليومي.*

---

## 🎯 Overview (فكرة المشروع)

Traditional air quality apps display raw numbers (like `AQI 140`) without explaining what they mean for an individual's specific health condition. **Nafas (نفس)** bridges this gap by combining live environmental data (`AQI`, `PM2.5`, `NO2`) with the user's health profile and daily symptom logs to deliver clear, actionable guidance in Arabic: **Is today safe or risky? Which hours are most dangerous? And when is the best window to go outside?**

---

## ✨ Key Features (المميزات الرئيسية)

* **Live Air Quality Monitoring:** Fetches real-time and 48-hour forecasted `PM2.5`, `NO2`, and `European AQI` data via the **Open-Meteo Air Quality API** based on GPS location (with automatic fallback support).
* **Personalized Health Profile:** Adapts risk thresholds and advice based on the user's condition (*Asthma, Chest Allergy, Sinus Allergy, Heart Condition, Pregnancy, or Healthy*).
* **Offline Rule-Based Health Engine (`AiHealthService`):** Computes personalized risk scores (`Safe`, `Caution`, `Danger`) by weighing pollutant levels against condition sensitivity and recent symptom severity—without requiring external AI API keys.
* **Daily Symptom Logging & Correlation Analytics:** Stores air quality and daily symptom ratings locally in **SQLite**, using `SQL INNER JOIN` queries to calculate how often poor air quality directly correlates with the user's flare-ups.
* **Proactive Alerts & Medical PDF Reports:** Schedules local notifications ahead of peak pollution hours and generates clean Arabic-supported PDF health reports for doctor visits.

---

## 🛠️ Tech Stack (التقنيات المستخدمة)

| Layer | Technology / Package |
| :--- | :--- |
| **Framework** | Flutter (Dart) |
| **Local Database** | SQLite (`sqflite`, `path`) |
| **Weather & Air Data** | Open-Meteo Air Quality API (`http`) |
| **Location Services** | `geolocator` |
| **Charts & Visualization** | `fl_chart` |
| **PDF & Printing** | `pdf`, `printing` |
| **Local Notifications** | `flutter_local_notifications` |

---

## 🗄️ Database Schema (SQLite)

The app uses a local `nafas.db` database consisting of three core tables:
1. `user_profile`: Stores the user's selected health condition (`condition_type`) and last update timestamp.
2. `air_quality_logs`: Records hourly `aqi`, `pm25`, `no2`, and localized status text indexed by `date`.
3. `symptom_logs`: Tracks daily user feeling levels (`1 = Good`, `2 = Moderate`, `3 = Bad`) and custom notes with a `UNIQUE` constraint per date.

---

## 📂 Project Structure

```text
lib/
├── core/
│   ├── database/
│   │   └── database_helper.dart      # SQLite setup, upserts, and SQL JOIN analytics
│   └── services/
│       ├── weather_service.dart      # GPS location & Open-Meteo API integration
│       ├── ai_health_service.dart    # Personalized risk scoring & seasonal advice
│       ├── notification_service.dart # Pre-danger local alerts
│       └── pdf_service.dart          # Arabic medical report generator
├── models/
│   └── health_models.dart            # Data models (UserProfile, AirQualityLog, SymptomLog)
├── screens/                          # Application UI screens
└── widgets/                          # Reusable UI cards and components

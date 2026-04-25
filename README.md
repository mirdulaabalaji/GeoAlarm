# 🚨 GeoAlarm

A **location-based smart alarm app** built with Flutter that triggers an alarm when you reach your destination.

---

## 📌 Motivation

Missing stops while traveling is a common problem for me. So my goal was to design a system that

- Continuously tracks location
- Works even when the app is minimized or phone is locked
- Triggers a reliable alarm at the destination
- Uses only free and open-source map services

---

## 🚀 Features

-  Select destination by tapping map or searching a place
-  Search places using OpenStreetMap (Nominatim API)
-  Draw real-time route using OSRM routing API
-  Live distance tracking
-  Background location tracking (works when app is closed)
-  Alarm triggers automatically on reaching destination
-  Fully free maps (OpenStreetMap — no Google Maps dependency)

---

## 🛠️ Tech Stack

### 🎯 Frontend

- **Flutter** (Dart)
- Material UI

### 📍 Location & Background Services

- `geolocator` → real-time GPS tracking
- `flutter_background_service` → background execution

### 🗺️ Maps & Routing (Free APIs)

- **OpenStreetMap** → map tiles
- **Nominatim API** → place search
- **OSRM API** → route generation

### 🔊 Alarm & Notifications

- `audioplayers` → alarm sound playback
- Local notification service → alert user

---

## 🧠 Core Logic

### 1. Destination Selection

User can:

- Tap on map → set destination
- Search location → convert to coordinates

---

### 2. Distance Calculation

Distance is continuously calculated using:

- Haversine formula (via custom utility)
- Real-time GPS updates

```
distance = calculateDistance(currentLat, currentLon, destLat, destLon)
```

---

### 3. Tracking System

GeoAlarm uses a **hybrid tracking model**:

#### Foreground Tracking

- Updates UI (map, distance)
- Runs when app is open

#### Background Tracking

- Runs as a persistent service
- Keeps tracking even when:
  - App is minimized
  - Screen is locked

---

### 4. Route Generation

Route is fetched dynamically using OSRM:

```
https://router.project-osrm.org/route/v1/driving/{lon1},{lat1};{lon2},{lat2}
```

Response is decoded into coordinates and drawn as a polyline.

---

### 5. Alarm Trigger System

```
IF distance <= radius AND alarm not triggered:
    play alarm sound
    show notification
```

- Radius is configurable (default: 200m)
- Ensures alarm triggers only once

---

### 6. Background Execution Flow

1. User presses **Start Tracking**
2. Destination is sent to background service
3. Background service:
   - Listens to GPS updates
   - Calculates distance
   - Triggers alarm if needed

4. Runs independently of UI lifecycle

---

## ⚙️ Setup Instructions

```bash
git clone https://github.com/yourusername/geoalarm.git
cd geoalarm
flutter pub get
flutter run
```

---

## ⚠️ Limitations

- Background tracking may be restricted by some Android battery optimizations
- Fully closed apps (force stop) may stop background service
- Depends on GPS accuracy

---

## 👨‍💻 Author - Me

Built as a practical project to explore real-time systems, mobile architecture, and background processing in Flutter. 

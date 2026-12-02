# I-WILL Greenhouse Mobile App

A modern, highly performant, and resilient Flutter-based mobile application designed for real-time greenhouse monitoring and IoT automation. The application is precisely adapted from the desktop/web version to fit the constraints, interactions, and design requirements of a native mobile experience.

---

## 📱 Features

The application features three main tabs with a clean and fluid navigation structure:

1. **Dashboard** (`/dashboard`):
   - Real-time IoT monitoring of essential agricultural sensors: Temperature, Humidity, pH, TDS, and Turbidity.
   - **Weather Widget (BMKG)** for Cikutra, Bandung: outdoor temperature, condition, dynamic SVG icon, location chip, humidity, wind speed and direction, plus an inside/outside temperature comparison. Weather is loaded from the `/api/weather` backend, the public BMKG endpoint, or directly through the API Indonesia BMKG gateway when an API key is configured. The widget always prefers live BMKG data; demo mode falls back to a clearly labelled simulation only when the network is unavailable.
   - Interactive `WaterLevel` tank visualization with a critical alerts threshold at **40%**.
   - Responsive quick-control switches for essential actuators: **Fan, Light, Water Pump, and Nutrient Pump**.
   - Connection and data status indicators.
   - ESP Node Dropdown Selector directly in the top app bar for seamless multi-node ESP-NOW node switching (`ESP_01`, `ESP_02`, `ESP_03`).

2. **Statistik & Analitik** (`/statistics`):
   - High-fidelity interactive sensor time-series line charts mapped directly to the agricultural token color scheme.
   - Summarized metric card displaying Minimum, Average, and Maximum telemetry parameters.
   - Smooth actuator usage bars representing active duration statistics.
   - Time range filtering: **Hari Ini (Today), Minggu Ini (Week), and Bulan Ini (Month)**.
   - Professional Excel file (.xlsx) export and sheet formatting with structured sheets: "Data sensor", "Pemakaian aktuator", and "Info".

3. **Vision Hub LIVE** (`/vision`):
   - Real-time video stream feeding from an AI object detection server using a high-efficiency MJPEG parser.
   - Live bounding-box overlay rendering object classifications (Leaves, Pests, Fruits) with high-precision confidence labels.
   - FPS counter overlay and live WebSocket reconnection status monitoring.

---

## 🎨 Design System & UX Principles

Built around the **Organic Agriculture & Modern Tech** philosophy, the mobile application strictly adheres to the **Antislop** crafting guidelines:

- **Elegant Aesthetics**: Tailored typography using **Fraunces** for elegant display titles/KPIs and **Inter** for crisp, highly readable body copy.
- **Physical Feel & Feedback**: Scale animations on tactile buttons (`scale(0.97)` on active press) and responsive haptic feedbacks.
- **Eco-Performance**: Low CPU overhead with static grey placeholders for loading states instead of battery-consuming shiny shimmer animations.
- **Reduced Motion Support**: Honoring accessibility preferences by automatically reducing animation durations when the user has "Reduce Motion" enabled.

---

## ⚙️ Setup & Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (>= 3.0.0)
- Android Studio or Xcode (for running on emulators/devices)
- Android/iOS device or emulator.

### Installation

1. Clone the repository and navigate to the project directory:
   ```bash
   cd greenhouse_flutter
   ```

2. Get the required Dart and Flutter dependencies:
   ```bash
   flutter pub get
   ```

3. Run the application:
   ```bash
   flutter run
   ```

4. Run the test suite:
   ```bash
   flutter test
   ```

---

## 🔌 Data Sources

- **Demo mode**: local deterministic simulation for sensors, statistics, and actuators. Weather still prefers live BMKG data and only uses a clearly labelled simulation as an offline fallback.
- **REST mode**: `/api/state`, `/api/history`, and `/api/actuator` for greenhouse telemetry. Weather resolves in this order:
  1. If **API Key BMKG** is set in Settings, the app calls the API Indonesia BMKG gateway directly (`/api/v1/cuaca?adm4=32.73.14.1002`).
  2. Otherwise, if a **Base URL API** is set, the app calls the backend `/api/weather` endpoint.
  3. Otherwise, the app calls the public BMKG endpoint (`api.bmkg.go.id/publik/prakiraan-cuaca?adm4=32.73.14.1002`).
  All three paths parse the same BMKG forecast fields (`temperature_c`/`t`, `weather_desc`, `humidity_percent`/`hu`, `wind_speed`/`ws`, `wind_direction`/`wd`, `local_datetime`, and the BMKG icon URL).
- **Vision Hub**: MJPEG frames from `/video_feed`, with optional WebSocket metadata for normalized detection boxes and labels.

### BMKG API Key

The public BMKG endpoint (`api.bmkg.go.id`) works without a key. In demo mode it is used automatically when no API key is configured; in REST mode the backend `/api/weather` endpoint is used first when no API key is configured. If you have an API key from the BMKG data gateway (for example API Indonesia), open **Pengaturan → Cuaca BMKG → API Key BMKG** and paste it there. The app sends the key as the `x-api-key` header and stores it only on the device.

> The API key is kept in the app's local settings (SharedPreferences). Do not ship a production build with a shared key; provision the key per user or keep it on your backend.

---

## 🗂️ Project Structure

The project has been organized following modular design best practices:
```
lib/
├── core/                  # Shared system components, styles, formats, haptics, and motions
│   ├── theme/             # Tokenized colors (AppColors) and Typography (AppType)
│   ├── widgets/           # Global design system widgets (Skeletons, notice banners, sheet)
│   └── format.dart        # Unified string formatting helpers
├── data/                  # SharedPreferences settings stores, API contracts, weather models, and data simulation
├── features/              # Feature modules
│   ├── dashboard/         # Dashboard monitoring, BMKG weather widget, and actuator controls
│   ├── statistics/        # History time-series analytics and Excel exporter
│   └── vision/            # WebSocket metadata parsing and MJPEG live stream client
└── state/                 # Application lifecycle, state controllers, and REST polling
```

---

## 📝 Document References

- Full mobile layout and component requirements are detailed in [desain_mobile.md](./desain_mobile.md).
- AI interaction policies and anti-slop rules are defined in [AGENTS.md](./AGENTS.md).

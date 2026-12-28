# iBolit

A university project: a telehealth app for Kazakhstan. The patient describes a complaint, the AI assistant suggests a specialist, the patient books a doctor and sees past visits in the medical card. All data is fake, payment is a mock.

| Folder | What it is |
|---|---|
| [backend/](backend/) | Django REST API (Docker + PostgreSQL) and web pages for doctors and the clinic. See [backend/README.md](backend/README.md) |
| [app/](app/) | iOS app (SwiftUI). API guide for it: [backend/IOS_GUIDE.md](backend/IOS_GUIDE.md) |

What is ready and what is not, in Russian: [ABOUT_PROJECT.md](ABOUT_PROJECT.md).

## Run the backend

```bash
cd backend
cp .env.example .env
docker compose up -d --build
docker compose exec web python manage.py migrate
docker compose exec web python manage.py seed_demo
```

- Swagger: http://localhost:8000/api/docs
- Doctor page with video calls: http://localhost:8000/doctor/
- Test patient page for calls: http://localhost:8000/patient/
- Clinic bookings: http://localhost:8000/clinic/

The AI assistant works without a key on keyword rules. For Gemini answers put your own key into `AI_API_KEY` in `backend/.env`.

## Run the iOS app

1. Start the backend.
2. Open `app/iBolit.xcodeproj` in Xcode on a Mac. The project targets iOS 26.5.
3. Run it in the Simulator and log in with the patient account.

The app uses `http://localhost:8000`, which is the Mac itself when it runs in the Simulator. For a real iPhone set `API_BASE_URL` in `Info.plist`, see [backend/IOS_GUIDE.md](backend/IOS_GUIDE.md).

Screens: sign up and log in, home, AI assistant, services, doctors, booking, consultations, medical card, profile.

Not finished in the app: the video call is a placeholder (it works between two browsers), there is no Verified badge, doctors are not filtered by service, and the 103 button is only on the home and AI screens.

## Demo accounts

`seed_demo` creates them. They work only on the local server.

| Who | Phone | Password | Where |
|---|---|---|---|
| Patient | `+77012345678` | `Demo-Ibolit-2026!` | iOS app, `/patient/` |
| Second patient | `+77019990001` | `Demo-Ibolit-2026!` | iOS app |
| Doctor (Amina Sadykova) | `+77010000001` | `Demo-Doctor-2026!` | `/doctor/` |
| Clinic admin | `admin` | `admin` | `/clinic/`, `/admin/` |

# Firebase Rules Configuration

## Realtime Database Rules

استخدم هذه القواعس في Firebase Console → Realtime Database → Rules

```json
{
  "rules": {
    // Trip catalog: public read, admin-only write
    "trips": {
      ".read": true,
      "$tripId": {
        ".write": "auth != null && root.child('users').child(auth.uid).child('isAdmin').val() == true"
      }
    },

    // Trip reviews - public read, authenticated write
    "trip_reviews": {
      ".read": true,
      "$tripId": {
        ".read": true,
        "$reviewId": {
          ".write": "auth != null && newData.child('userId').val() == auth.uid",
          ".validate": "newData.hasChildren(['userId','userName','rating','comment','createdAtEpoch']) && newData.child('rating').isNumber() && newData.child('rating').val() >= 1 && newData.child('rating').val() <= 5"
        }
      }
    },

    // User profiles - private, admin can manage roles
    "users": {
      "$uid": {
        ".read": "$uid == auth.uid || (auth != null && root.child('users').child(auth.uid).child('isAdmin').val() == true)",
        ".write": "auth != null && ((($uid == auth.uid) && ((!data.exists() && newData.child('isAdmin').val() == false) || (data.exists() && newData.child('isAdmin').val() == data.child('isAdmin').val()))) || root.child('users').child(auth.uid).child('isAdmin').val() == true)"
      }
    },

    // Bookings: owner creates pending requests / cancels / rates; only admin changes status
    "bookings": {
      "$uid": {
        ".read": "$uid == auth.uid || (auth != null && root.child('users').child(auth.uid).child('isAdmin').val() == true)",
        "$bookingId": {
          ".write": "auth != null && (root.child('users').child(auth.uid).child('isAdmin').val() == true || (auth.uid == $uid && ((!data.exists() && newData.child('status').val() == 'pending' && newData.child('userId').val() == $uid) || (data.exists() && (newData.child('status').val() == data.child('status').val() || (newData.child('status').val() == 'cancelled' && (data.child('status').val() == 'pending' || data.child('status').val() == 'accepted')))))))"
        }
      }
    },

    // Admin mirror of all bookings (dashboard + Cloud Functions)
    "bookings_all": {
      ".read": "auth != null && root.child('users').child(auth.uid).child('isAdmin').val() == true",
      "$bookingKey": {
        ".write": "auth != null && (root.child('users').child(auth.uid).child('isAdmin').val() == true || ((!data.exists() && newData.child('userId').val() == auth.uid && newData.child('status').val() == 'pending') || (data.exists() && data.child('userId').val() == auth.uid && (newData.child('status').val() == data.child('status').val() || (newData.child('status').val() == 'cancelled' && (data.child('status').val() == 'pending' || data.child('status').val() == 'accepted'))))))"
      }
    },

    // Favorites
    "favorites": {
      "$uid": {
        ".read": "$uid == auth.uid",
        ".write": "$uid == auth.uid"
      }
    },

    // Email index for uniqueness checks
    "email_index": {
      "$emailKey": {
        ".read": "auth != null",
        ".write": "auth != null && (!data.exists() || data.child('uid').val() == auth.uid)"
      }
    },

    // Activity logs per user
    "user_activity": {
      "$uid": {
        ".read": "$uid == auth.uid || (auth != null && root.child('users').child(auth.uid).child('isAdmin').val() == true)",
        ".write": "$uid == auth.uid || (auth != null && root.child('users').child(auth.uid).child('isAdmin').val() == true)"
      }
    },

    // FCM device tokens (used by Cloud Functions for push notifications)
    "user_tokens": {
      "$uid": {
        ".read": "auth != null && (auth.uid == $uid || root.child('users').child(auth.uid).child('isAdmin').val() == true)",
        ".write": "auth != null && (auth.uid == $uid || root.child('users').child(auth.uid).child('isAdmin').val() == true)"
      }
    },

    // System settings + hidden-trip suppressions
    "system": {
      ".read": true,
      ".write": "auth != null && root.child('users').child(auth.uid).child('isAdmin').val() == true"
    }
  }
}
```

> ملاحظة: انسخ نفس القواعد من `database.rules.json` مباشرة (هو المصدر الرسمي)، لأن قواعد `bookings_all` ضرورية لظهور كل الحجوزات في لوحة الأدمن ولعمل إشعارات الباك إند (Push + Email).

---

## Firebase Storage Rules

استخدم هذه القواعس في Firebase Console → Storage → Rules

```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // Trip media
    match /trips/{tripId}/{allPaths=**} {
      allow read: if true;
      allow write: if request.auth != null;
    }

    // User profile photos
    match /users/{userId}/{allPaths=**} {
      allow read: if request.auth != null && request.auth.uid == userId;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

---

## CORS Configuration

تم بالفعل إعداده في `cors.json`:

```json
[
  {
    "origin": ["*"],
    "method": ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    "responseHeader": [
      "Content-Type",
      "Authorization",
      "x-goog-resumable",
      "x-goog-meta-*"
    ],
    "maxAgeSeconds": 3600
  }
]
```

لتطبيقها على Cloud Storage:

```bash
gsutil cors set cors.json gs://YOUR_BUCKET_NAME
```

---

## خطوات التطبيق

### 1. Realtime Database Rules

1. ادخل [Firebase Console](https://console.firebase.google.com)
2. اختر المشروع: `app_transport`
3. اذهب إلى: Realtime Database → Rules
4. انسخ الكود من الأعلى والصقه
5. اضغط Publish

### 2. Storage Rules

1. اذهب إلى: Storage → Rules
2. استبدل الكود الحالي بالقواعد في قسم Storage Rules أعلاه
3. اضغط Publish

### 3. التحقق

- ✅ اذهب إلى Admin Dashboard
- ✅ أضف رحلة جديدة
- ✅ حاول رفع صورة
- ✅ تحقق من Storage Console لمعرفة إذا تم تحميل الصورة

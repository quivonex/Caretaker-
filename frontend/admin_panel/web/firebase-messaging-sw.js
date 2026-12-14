// Firebase Cloud Messaging service worker for the Admin Panel (web).
// Shows push notifications while the admin panel tab is closed or in
// the background.
//
// Values match lib/firebase_options.dart (web).
importScripts("https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.13.2/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: "AIzaSyAslaffsGhf9GbwdeC_sagN8wVBlp2Ub6Y",
  appId: "1:212756799885:web:55f54ef2cdd230071eddc4",
  messagingSenderId: "212756799885",
  projectId: "caretaker-465cb",
  authDomain: "caretaker-465cb.firebaseapp.com",
  storageBucket: "caretaker-465cb.firebasestorage.app",
});

const messaging = firebase.messaging();

// Clicking a notification opens (or focuses) the admin panel.
self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  event.waitUntil(
    clients.matchAll({ type: "window", includeUncontrolled: true }).then((list) => {
      for (const client of list) {
        if ("focus" in client) return client.focus();
      }
      return clients.openWindow("/");
    })
  );
});

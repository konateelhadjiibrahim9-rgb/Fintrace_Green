/*
 * Firebase Cloud Messaging service worker for the production Web build.
 *
 * The Flutter test environment disables FCM initialization, so this worker is
 * not used by isolated emulator tests. Keep this file in sync with the Web
 * FirebaseOptions used by the production application.
 */
importScripts(
  'https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js',
);
importScripts(
  'https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js',
);

firebase.initializeApp({
  apiKey: 'AIzaSyAeWGj-gdUt7h-n3Inui_iloc0U4Zg2SGc',
  appId: '1:342190240660:web:0528ce34659649066bd581',
  messagingSenderId: '342190240660',
  projectId: 'fintrace-green-pro',
  authDomain: 'fintrace-green-pro.firebaseapp.com',
  storageBucket: 'fintrace-green-pro.firebasestorage.app',
  measurementId: 'G-Y03HF67S18',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const notification = payload.notification || {};
  const title = notification.title || 'FinTrace Green';
  const options = {
    body: notification.body || 'Nouvelle notification',
    icon: '/icons/Icon-192.png',
    data: payload.data || {},
  };

  self.registration.showNotification(title, options);
});

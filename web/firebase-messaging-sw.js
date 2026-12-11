importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyB4Cbk8BX93NX6OzZaIM7RVGu7XhW2JfF0',
  authDomain: 'boibritto-dev.firebaseapp.com',
  projectId: 'boibritto-dev',
  storageBucket: 'boibritto-dev.firebasestorage.app',
  messagingSenderId: '696016168694',
  appId: '1:696016168694:web:75c06814f386542db72ed7',
});

firebase.messaging(); // notification payloads are displayed automatically
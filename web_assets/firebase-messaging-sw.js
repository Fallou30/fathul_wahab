// Ouverture hors connexion et notifications quand le site est fermé.
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js');
const config = Object.fromEntries(new URL(location.href).searchParams);
if (config.apiKey) {
  firebase.initializeApp(config);
  firebase.messaging();
}

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

// Réseau d'abord (pour les mises à jour), copie gardée si le réseau manque.
self.addEventListener('fetch', (event) => {
  const { request } = event;
  const host = new URL(request.url).hostname;
  const ours = host === location.hostname || host.endsWith('gstatic.com') || host === 'fonts.googleapis.com';
  if (request.method !== 'GET' || !ours) return;
  event.respondWith(caches.open('fw-v1').then(async (cache) => {
    try {
      const response = await fetch(request);
      if (response.ok) cache.put(request, response.clone());
      return response;
    } catch (error) {
      const saved = await cache.match(request);
      if (saved) return saved;
      throw error;
    }
  }));
});

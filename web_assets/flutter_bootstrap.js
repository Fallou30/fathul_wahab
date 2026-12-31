{{flutter_js}}
{{flutter_build_config}}
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.getRegistration().then((r) => {
    const url = r?.active?.scriptURL ?? '';
    if (!url.includes('firebase-messaging-sw.js')) {
      navigator.serviceWorker.register('firebase-messaging-sw.js');
    }
  });
}
_flutter.loader.load();

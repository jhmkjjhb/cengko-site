// 只负责主机离线提醒的手机推送，不缓存任何页面。
self.addEventListener('push', e => {
  let d = {}; try { d = e.data.json(); } catch {}
  e.waitUntil(self.registration.showNotification(d.title || '主机提醒', { body: d.body || '点开查看主机状态', icon: '/public/assets/favicon.png' }));
});
self.addEventListener('notificationclick', e => {
  e.notification.close();
  e.waitUntil(self.clients.matchAll({ type: 'window' }).then(c => { const w = c.find(x => new URL(x.url).pathname === '/admin.html'); return w ? w.focus() : self.clients.openWindow('/admin.html'); }));
});

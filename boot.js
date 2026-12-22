// Runs before the first paint: applies the saved theme, accent and language without a flash.
(function () {
  var p
  try { p = JSON.parse(localStorage.getItem('latent.prefs') || 'null') } catch (e) { p = null }
  p = p || {}
  var d = document.documentElement
  var dark = p.theme === 'dark' || (p.theme !== 'light' && matchMedia('(prefers-color-scheme: dark)').matches)
  d.dataset.theme = dark ? 'dark' : 'light'
  d.dataset.accent = p.accent || 'burgundy'
  d.dataset.motion = p.motion === false ? 'off' : 'on'
  d.lang = p.lang === 'en' ? 'en' : 'ru'
  document.querySelector('meta[name="theme-color"]').content = dark ? '#0E0E10' : '#F4F4F6'
})()

const main = document.querySelector('#content');
const nav = document.querySelector('#nav-links');
const menu = document.querySelector('#menu-toggle');
const pages = Object.create(null);
const titles = Object.create(null);
const button = (label, route, style = '', glyph = '') =>
  `<a class="btn ${style}" href="#${route}">${glyph ? icon(glyph) : ''}${label}</a>`;
let current = '';
function currentRoute() {
  let key;
  try { key = decodeURIComponent(location.hash.slice(1)); } catch {}
  return Object.hasOwn(pages, key) ? key : 'start';
}
function closeMenu() {
  nav.classList.remove('open');
  menu.setAttribute('aria-expanded', 'false');
}
function render() {
  const route = currentRoute();
  if (current === route) return;
  const initial = !current;
  current = route;
  main.innerHTML = localizeAssets(pages[route]());
  document.title = `${titles[route]} · LUMO Lernen · Interne Vorschau`;
  const group = route.startsWith('fach-') ? 'lernen' : route;
  for (const a of nav.querySelectorAll('a')) {
    if (a.hash === '#' + group) a.setAttribute('aria-current', 'page');
    else a.removeAttribute('aria-current');
  }
  closeMenu();
  if (!initial) main.focus({preventScroll: true});
  window.scrollTo({top: 0, behavior: 'instant'});
}
menu.addEventListener('click', () => menu.setAttribute('aria-expanded', String(nav.classList.toggle('open'))));
document.addEventListener('keydown', e => {
  if (e.key === 'Escape' && nav.classList.contains('open')) { closeMenu(); menu.focus(); }
});
document.querySelector('#skip-content').addEventListener('click', e => {
  e.preventDefault(); main.focus(); main.scrollIntoView({block: 'start'});
});
window.addEventListener('hashchange', render);

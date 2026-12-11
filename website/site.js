const root = document.documentElement;
const themeButton = document.querySelector('.theme');

function applyTheme(theme) {
  const dark = theme === 'dark';
  root.dataset.theme = dark ? 'dark' : 'light';
  themeButton.textContent = dark ? 'Light mode' : 'Dark mode';
  document.querySelector('meta[name="theme-color"]').content = dark ? '#1c1b19' : '#faf9f6';
}

try {
  applyTheme(localStorage.getItem('kept-theme'));
} catch {
  applyTheme('light');
}

themeButton.addEventListener('click', () => {
  applyTheme(root.dataset.theme === 'light' ? 'dark' : 'light');
  try {
    localStorage.setItem('kept-theme', root.dataset.theme);
  } catch {
    // Theme switching also works when browser storage is unavailable.
  }
});

const menu = document.querySelector('.menu');
menu.addEventListener('click', () => {
  const open = menu.getAttribute('aria-expanded') !== 'true';
  menu.setAttribute('aria-expanded', open);
  if (open) document.querySelector('#nav a').focus();
});
document.addEventListener('click', event => {
  if (!menu.contains(event.target)) menu.setAttribute('aria-expanded', 'false');
});
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && menu.getAttribute('aria-expanded') === 'true') {
    menu.setAttribute('aria-expanded', 'false');
    menu.focus();
  }
});

const captures = [
  { title: 'Italian Riviera', kind: 'image', image: 'cove.webp', alt: 'A sailboat off the Italian coast', note: 'Follow the cliff path for a view of the bay.', favorite: true },
  { title: 'Design details', kind: 'text', text: 'The details are not the details. They make the design.', note: 'Charles Eames' },
  { title: 'Light & shadow', kind: 'image', image: 'architecture.webp', alt: 'An olive tree against the sunlit wall of a concrete house' },
  { title: 'Forma — Type study', kind: 'snip', image: 'forma.svg', alt: 'Orange and black graphic poster reading Forma', note: 'An idea for the exhibition poster.' },
  { title: 'Kept on GitHub', kind: 'link', text: 'https://github.com/yc-codes/Kept', note: 'Source code and release notes.' },
  { title: 'Alpine morning', kind: 'snip', image: 'alpine.webp', alt: 'Alpine peaks and a cabin beside a lake', note: 'Look at the light across the ridge.', favorite: true },
  { title: 'Studio notes', kind: 'text', text: 'Try warmer colors, tactile textures, and more room for the type.', note: 'For Friday’s review.' },
  { title: 'Desert studies', kind: 'image', image: 'desert.webp', alt: 'Red sandstone formations beneath blue sky' },
  { title: 'Coastal walk', kind: 'image', image: 'coast.webp', alt: 'Gentle waves on the beach at sunset' },
  { title: 'Newsreader', kind: 'link', text: 'https://fonts.google.com/specimen/Newsreader', note: 'A typeface for the reading list.', favorite: true },
  { sample: 'photo', title: 'Dolomites, Italy', kind: 'image', image: 'dolomites.webp', alt: 'A cabin in a mountain meadow in the Dolomites, Italy', note: 'A postcard for the summer travel journal.' },
  { sample: 'note', title: 'A little reminder', kind: 'snip', image: 'note.webp', alt: 'Yellow note with the words “Save now, find later.”', note: 'Save now, find later.' },
  { sample: 'butterfly', title: 'Monarch butterfly', kind: 'image', image: 'butterfly.webp', alt: 'An orange monarch butterfly sticker' },
  { title: 'Type pairings', kind: 'text', text: 'A bold grotesk with a quiet editorial italic.' },
  { sample: 'bookmark', title: 'Design resources', kind: 'link', text: 'https://www.figma.com/community', note: 'Reference for the next moodboard.' },
];

const search = document.querySelector('#search');
const filters = [...document.querySelectorAll('[data-filter]')];
const library = document.querySelector('.library');
const sidebar = library.querySelector('.toggle');
const count = document.querySelector('#result-count');
const results = document.querySelector('#results');
const template = document.querySelector('#capture-template');
const dialog = document.querySelector('#item-dialog');
const detail = document.querySelector('#item-detail');
const favorite = document.querySelector('#favorite');
let activeFilter = 'all';
let selectedCapture;
let captureOpener;

function updateFavorite() {
  favorite.setAttribute('aria-pressed', Boolean(selectedCapture.favorite));
  favorite.querySelector('span').textContent = selectedCapture.favorite ? 'Remove from Favorites' : 'Add to Favorites';
}

function filterMatches(capture, filter) {
  if (filter === 'favorites') return capture.favorite;
  if (filter === 'image') return Boolean(capture.image);
  return filter === 'all' || filter === capture.kind;
}

function captureImage(capture) {
  const image = document.createElement('img');
  image.src = 'assets/' + capture.image;
  image.alt = capture.alt;
  return image;
}

function showCapture(capture, opener) {
  selectedCapture = capture;
  captureOpener = opener;
  document.querySelector('#item-title').textContent = capture.title;
  detail.replaceChildren();
  if (capture.image) {
    detail.append(captureImage(capture));
  } else {
    const content = document.createElement(capture.kind === 'link' ? 'a' : 'blockquote');
    if (capture.kind === 'link') content.href = capture.text;
    content.textContent = capture.text;
    detail.append(content);
  }
  if (capture.note) {
    const note = document.createElement('p');
    note.textContent = capture.note;
    detail.append(note);
  }
  updateFavorite();
  dialog.showModal();
}

document.querySelectorAll('.scraps button').forEach(button => {
  const sample = captures.find(item => item.sample === button.dataset.sample);
  button.addEventListener('click', () => showCapture(sample, button));
});

function createCard(capture) {
  const card = template.content.firstElementChild.cloneNode(true);
  const preview = card.querySelector('.capture-preview');
  card.dataset.kind = capture.kind;
  if (capture.image) {
    if (capture.sample) preview.classList.add('cutout');
    preview.append(captureImage(capture));
  } else if (capture.kind === 'link') {
    preview.textContent = new URL(capture.text).hostname;
  } else {
    preview.textContent = capture.text;
  }
  card.querySelector('use').setAttribute('href', '#' + capture.kind);
  card.querySelector('strong').textContent = capture.title;
  if (!capture.favorite) card.querySelector('.star').remove();
  card.addEventListener('click', () => showCapture(capture, card));
  return card;
}

function render() {
  const words = search.value.toLowerCase().trim().split(/\s+/);
  const matches = captures.filter(capture => {
    const searchable = [capture.title, capture.text, capture.note, capture.alt].join(' ').toLowerCase();
    return filterMatches(capture, activeFilter) && words.every(word => searchable.includes(word));
  });
  filters.forEach(button => {
    button.querySelector('small').textContent = captures.filter(item => filterMatches(item, button.dataset.filter)).length;
  });
  count.textContent = matches.length + (matches.length === 1 ? ' item' : ' items');
  results.replaceChildren(...matches.map(createCard));
  document.querySelector('.empty').hidden = matches.length !== 0;
}

favorite.addEventListener('click', () => {
  selectedCapture.favorite = !selectedCapture.favorite;
  updateFavorite();
  render();
});
dialog.addEventListener('close', () => {
  if (dialog.open) return;
  // Changing favorites rebuilds the grid and may remove the opener from the current filter.
  const replacement = [...results.querySelectorAll('strong')].find(label => label.textContent === selectedCapture.title);
  const target = captureOpener?.isConnected ? captureOpener : replacement?.closest('button');
  (target || search).focus({ preventScroll: true });
});

search.addEventListener('input', render);
document.addEventListener('keydown', event => {
  if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k' && !document.querySelector('dialog[open]')) {
    event.preventDefault();
    search.focus();
    search.select();
  }
});
filters.forEach(button => button.addEventListener('click', () => {
  activeFilter = button.dataset.filter;
  filters.forEach(filter => filter.setAttribute('aria-pressed', filter === button));
  document.querySelector('#library-title').textContent = button.querySelector('span').textContent;
  render();
}));
document.querySelector('.empty button').addEventListener('click', () => {
  search.value = '';
  filters[0].click();
  search.focus();
});
sidebar.addEventListener('click', () => {
  sidebar.setAttribute('aria-expanded', !library.classList.toggle('collapsed'));
});
const views = document.querySelectorAll('.views button');
views.forEach(button => button.addEventListener('click', () => {
  views.forEach(view => view.setAttribute('aria-pressed', view === button));
  results.dataset.view = button.dataset.view;
}));
render();

const films = document.querySelector('#films');
const videos = films.querySelectorAll('video');
const options = films.querySelectorAll('.film-options button');
function playFilm(index) {
  options.forEach((option, i) => option.setAttribute('aria-pressed', index === i));
  videos.forEach((video, i) => {
    video.hidden = index !== i;
    video.pause();
  });
  videos[index].currentTime = 0;
  videos[index].play().catch(() => {}); // Native controls remain available if autoplay is blocked.
}
options.forEach((option, index) => option.addEventListener('click', () => playFilm(index)));
document.querySelector('a[href="#films"]').addEventListener('click', event => {
  event.preventDefault();
  films.showModal();
  playFilm(0);
});
if (location.hash === '#films') films.showModal();
films.addEventListener('close', () => videos.forEach(video => video.pause()));
document.querySelectorAll('dialog').forEach(modal => {
  modal.addEventListener('click', event => {
    if (event.target !== modal) return;
    const rect = modal.getBoundingClientRect();
    if (event.clientX < rect.left || event.clientX > rect.right || event.clientY < rect.top || event.clientY > rect.bottom) modal.close();
  });
});

// Agents: the "Kept fix last 4" demo. The page ships its finished frame; this plays the story once when
// the demo scrolls into view, and again on Replay.
const agentDemo = document.querySelector('.agent-demo');
const typed = agentDemo.querySelector('.demo-typed');
const request = typed.textContent;
const call = agentDemo.querySelector('.demo-call');
const shots = [...agentDemo.querySelectorAll('.demo-shots li')];
const done = agentDemo.querySelector('.demo-done');
const replay = agentDemo.querySelector('.demo-replay');
let demoTimer;

function playDemo() {
  clearTimeout(demoTimer);
  agentDemo.classList.add('playing');
  typed.textContent = '';
  [call, done, ...shots].forEach(element => element.classList.add('waiting'));
  shots.forEach(shot => shot.classList.remove('fixed'));

  // Each step waits its delay after the one before it.
  const steps = [];
  for (let length = 1; length <= request.length; length++) {
    steps.push([length === 1 ? 600 : 70, () => { typed.textContent = request.slice(0, length); }]);
  }
  steps.push([450, () => call.classList.remove('waiting')]);
  shots.forEach((shot, index) => steps.push([index ? 160 : 500, () => shot.classList.remove('waiting')]));
  shots.forEach((shot, index) => steps.push([index ? 750 : 900, () => shot.classList.add('fixed')]));
  steps.push([500, () => {
    done.classList.remove('waiting');
    agentDemo.classList.remove('playing');
  }]);

  (function next() {
    const step = steps.shift();
    if (!step) return;
    demoTimer = setTimeout(() => {
      step[1]();
      next();
    }, step[0]);
  })();
}

if (!matchMedia('(prefers-reduced-motion: reduce)').matches && 'IntersectionObserver' in window) {
  replay.hidden = false;
  replay.addEventListener('click', playDemo);
  const seen = new IntersectionObserver(entries => {
    if (entries.some(entry => entry.isIntersecting)) {
      seen.disconnect();
      playDemo();
    }
  }, { threshold: 0.6 });
  seen.observe(agentDemo);
}

// Agents: the terminal command for each agent. Kept keeps its server at the same path on every Mac.
const installTabs = [...document.querySelectorAll('[data-agent]')];
const installCodes = [...document.querySelectorAll('[data-command]')];
const installCopy = document.querySelector('#install-copy');
const installNote = document.querySelector('#install-note');
let noteTimer;

function shownInstall() {
  return installCodes.find(code => code.classList.contains('on'));
}

installTabs.forEach(tab => tab.addEventListener('click', () => {
  clearTimeout(noteTimer);
  installTabs.forEach(other => other.setAttribute('aria-pressed', String(other === tab)));
  installCodes.forEach(code => code.classList.toggle('on', code.dataset.command === tab.dataset.agent));
  installNote.textContent = shownInstall().dataset.note;
}));

installCopy.addEventListener('click', async () => {
  const code = shownInstall();
  let copied = true;
  try {
    await navigator.clipboard.writeText(code.textContent);
  } catch {
    // No clipboard access: select the command so one keystroke copies it.
    copied = false;
    getSelection().selectAllChildren(code);
  }
  installNote.textContent = copied ? 'Copied to your clipboard.' : 'Selected. Press ⌘C to copy.';
  clearTimeout(noteTimer);
  noteTimer = setTimeout(() => { installNote.textContent = shownInstall().dataset.note; }, 2400);
});

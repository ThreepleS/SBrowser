const { ipcRenderer } = require('electron');
const fs = require('fs');
const path = require('path');
const os = require('os');

// SBrowser Renderer Logic
window.onerror = (msg, url, line, col, error) => {
  console.error('Renderer error:', msg, url, line, col, error);
};

// Physical Disk Persistence Directory
const storageDir = path.join(os.homedir(), '.sbrowser_data');
if (!fs.existsSync(storageDir)) {
  fs.mkdirSync(storageDir, { recursive: true });
}

const sessionFile = path.join(storageDir, 'session.json');
const historyFile = path.join(storageDir, 'history.json');
const bookmarksFile = path.join(storageDir, 'bookmarks.json');
const settingsFile = path.join(storageDir, 'settings.json');

// Persistent Data Loaders
function loadHistory() {
  try {
    if (fs.existsSync(historyFile)) {
      return JSON.parse(fs.readFileSync(historyFile, 'utf-8'));
    }
  } catch (err) {
    console.error('Failed to load history:', err);
  }
  return [];
}

function saveHistory() {
  try {
    fs.writeFileSync(historyFile, JSON.stringify(historyLog.slice(0, 500), null, 2), 'utf-8');
  } catch (err) {
    console.error('Failed to save history:', err);
  }
}

function loadBookmarks() {
  try {
    if (fs.existsSync(bookmarksFile)) {
      return JSON.parse(fs.readFileSync(bookmarksFile, 'utf-8'));
    }
  } catch (err) {
    console.error('Failed to load bookmarks:', err);
  }
  return [];
}

function saveBookmarks() {
  try {
    fs.writeFileSync(bookmarksFile, JSON.stringify(bookmarks, null, 2), 'utf-8');
  } catch (err) {
    console.error('Failed to save bookmarks:', err);
  }
}

function loadSettings() {
  try {
    if (fs.existsSync(settingsFile)) {
      return JSON.parse(fs.readFileSync(settingsFile, 'utf-8'));
    }
  } catch (err) {
    console.error('Failed to load settings:', err);
  }
  return { theme: 'dark-obsidian' };
}

function saveSettings(settings) {
  try {
    fs.writeFileSync(settingsFile, JSON.stringify(settings, null, 2), 'utf-8');
  } catch (err) {
    console.error('Failed to save settings:', err);
  }
}

let historyLog = loadHistory();
let bookmarks = loadBookmarks();
let settings = loadSettings();

// State
let tabs = [];
let activeTabId = null;
let tabCounter = 0;
let isRestoringSession = false;

// DOM Elements
const tabsList = document.getElementById('tabs-list');
const btnNewTab = document.getElementById('btn-new-tab');

// Toast Notification
const toastNotification = document.getElementById('toast-notification');
const toastMessage = document.getElementById('toast-message');
let toastTimer = null;

function showToast(message) {
  if (toastTimer) clearTimeout(toastTimer);
  toastMessage.textContent = message;
  toastNotification.classList.remove('hidden');

  toastTimer = setTimeout(() => {
    toastNotification.classList.add('hidden');
    toastTimer = null;
  }, 2800);
}

// In-development buttons
document.querySelectorAll('.placeholder-trigger').forEach((el) => {
  el.addEventListener('click', (e) => {
    e.stopPropagation();
    const featureName = el.getAttribute('data-feature') || 'Эта функция';
    showToast(`${featureName} — в разработке`);
  });
});

// Windows Controls
const btnWinMinimize = document.getElementById('btn-win-minimize');
const btnWinMaximize = document.getElementById('btn-win-maximize');
const btnWinClose = document.getElementById('btn-win-close');
const iconWinMaximize = document.getElementById('icon-win-maximize');
const iconWinRestore = document.getElementById('icon-win-restore');

btnWinMinimize.addEventListener('click', () => ipcRenderer.send('window:minimize'));
btnWinMaximize.addEventListener('click', () => ipcRenderer.send('window:maximize'));
btnWinClose.addEventListener('click', () => {
  saveSession();
  ipcRenderer.send('window:close');
});

ipcRenderer.on('app:prepare-close', () => {
  saveSession();
  ipcRenderer.send('app:ready-to-close');
});

ipcRenderer.on('window:state-changed', (event, { isMaximized }) => {
  if (isMaximized) {
    iconWinMaximize.classList.add('hidden');
    iconWinRestore.classList.remove('hidden');
  } else {
    iconWinMaximize.classList.remove('hidden');
    iconWinRestore.classList.add('hidden');
  }
});

// Navigation & Toolbar
const btnBack = document.getElementById('btn-back');
const btnForward = document.getElementById('btn-forward');
const btnReload = document.getElementById('btn-reload');
const reloadIcon = document.getElementById('reload-icon');
const stopIcon = document.getElementById('stop-icon');
const btnHome = document.getElementById('btn-home');
const addressBar = document.getElementById('address-bar');
const securityBadge = document.getElementById('security-badge');
const loadingBar = document.getElementById('loading-bar');
const btnBookmark = document.getElementById('btn-bookmark');

// Theme Switcher
const btnThemeSwitcher = document.getElementById('btn-theme-switcher');
const themeDropdown = document.getElementById('theme-dropdown');

function applyTheme(themeName) {
  document.documentElement.setAttribute('data-theme', themeName);
  settings.theme = themeName;
  saveSettings(settings);

  document.querySelectorAll('.theme-option').forEach(opt => {
    opt.classList.toggle('active', opt.getAttribute('data-theme-name') === themeName);
  });
}

applyTheme(settings.theme || 'dark-obsidian');

btnThemeSwitcher.addEventListener('click', (e) => {
  e.stopPropagation();
  themeDropdown.classList.toggle('hidden');
});

document.querySelectorAll('.theme-option').forEach(opt => {
  opt.addEventListener('click', () => {
    const themeName = opt.getAttribute('data-theme-name');
    applyTheme(themeName);
    themeDropdown.classList.add('hidden');
  });
});

document.addEventListener('click', (e) => {
  if (!themeDropdown.contains(e.target) && e.target !== btnThemeSwitcher) {
    themeDropdown.classList.add('hidden');
  }
});

// Bookmarks & History Panels
const btnBookmarksPanel = document.getElementById('btn-bookmarks-panel');
const btnHistoryPanel = document.getElementById('btn-history-panel');
const btnDevtools = document.getElementById('btn-devtools');
const sidePanel = document.getElementById('side-panel');
const sidePanelTitle = document.getElementById('side-panel-title');
const sidePanelContent = document.getElementById('side-panel-content');
const btnClosePanel = document.getElementById('btn-close-panel');
const webviewsContainer = document.getElementById('webviews-container');

// Session Persistence: Physical Disk File
function saveSession() {
  if (isRestoringSession || tabs.length === 0) return;
  try {
    const sessionData = {
      tabs: tabs.map(t => {
        const wv = document.getElementById(`webview-${t.id}`);
        let currentUrl = t.url || '';
        let currentTitle = t.title || 'Новая вкладка';

        if (wv && typeof wv.getURL === 'function') {
          try {
            const liveUrl = wv.getURL();
            if (liveUrl && !liveUrl.startsWith('about:')) {
              currentUrl = liveUrl;
            }
          } catch (e) {}
        }

        if (wv && typeof wv.getTitle === 'function') {
          try {
            const liveTitle = wv.getTitle();
            if (liveTitle) {
              currentTitle = liveTitle;
            }
          } catch (e) {}
        }

        const isSpeed = t.isSpeedDial || !currentUrl || currentUrl === 'about:blank';
        return {
          url: isSpeed ? '' : currentUrl,
          title: currentTitle,
          isSpeedDial: isSpeed,
          favicon: t.favicon || null
        };
      }),
      activeIndex: Math.max(0, tabs.findIndex(t => t.id === activeTabId))
    };
    fs.writeFileSync(sessionFile, JSON.stringify(sessionData, null, 2), 'utf-8');
  } catch (err) {
    console.error('Failed to save session to disk:', err);
  }
}

function restoreSession() {
  try {
    if (fs.existsSync(sessionFile)) {
      const content = fs.readFileSync(sessionFile, 'utf-8');
      const data = JSON.parse(content);
      if (data && Array.isArray(data.tabs) && data.tabs.length > 0) {
        isRestoringSession = true;
        // Clear DOM before populating
        tabsList.innerHTML = '';
        webviewsContainer.innerHTML = '';
        tabs = [];
        tabCounter = 0;

        data.tabs.forEach((tabItem) => {
          createTab(tabItem.url, tabItem.title, tabItem.isSpeedDial, tabItem.favicon);
        });

        isRestoringSession = false;

        const targetTab = tabs[data.activeIndex] || tabs[0];
        if (targetTab) {
          activateTab(targetTab.id);
        }
        saveSession();
        return true;
      }
    }
  } catch (err) {
    console.error('Failed to restore session from disk:', err);
    isRestoringSession = false;
  }
  return false;
}

window.addEventListener('beforeunload', () => {
  saveSession();
});

// URL formatting
function formatInputToUrl(input) {
  const trimmed = input.trim();
  if (!trimmed) return 'about:blank';

  if (/^(https?:\/\/|file:\/\/|chrome:\/\/|about:)/i.test(trimmed)) {
    return trimmed;
  }

  const isDomain = /^([a-zA-Z0-9-]+\.)+[a-zA-Z]{2,}(:\d+)?(\/.*)?$/.test(trimmed) || /^localhost(:\d+)?(\/.*)?$/i.test(trimmed);
  if (isDomain) {
    return `https://${trimmed}`;
  }

  return `https://www.google.com/search?q=${encodeURIComponent(trimmed)}`;
}

function updateOmniboxDisplay(tab) {
  if (!tab || tab.isSpeedDial) {
    addressBar.value = '';
    securityBadge.classList.remove('secure');
    return;
  }

  addressBar.value = tab.url;
  if (tab.url.startsWith('https://')) {
    securityBadge.classList.add('secure');
  } else {
    securityBadge.classList.remove('secure');
  }
}

// Live Clock in Speed Dial
function updateSpeedDialClock(clockEl) {
  if (!clockEl) return;
  const now = new Date();
  const hours = String(now.getHours()).padStart(2, '0');
  const minutes = String(now.getMinutes()).padStart(2, '0');
  clockEl.textContent = `${hours}:${minutes}`;
}

// Speed Dial Generator (ZERO EMOJIS, PURE SVG)
function createSpeedDialElement(tabId) {
  const div = document.createElement('div');
  div.className = 'speed-dial-view';
  div.id = `speed-dial-${tabId}`;

  div.innerHTML = `
    <div class="speed-dial-hero">
      <h1 class="speed-dial-title" id="speed-dial-clock-${tabId}">12:00</h1>
      <p class="speed-dial-tagline">SBrowser — Приватный и быстрый</p>
    </div>

    <div class="speed-dial-search-container">
      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="var(--accent-color)" stroke-width="2.3">
        <circle cx="11" cy="11" r="8"></circle>
        <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
      </svg>
      <input type="text" class="speed-dial-search-input" placeholder="Поиск в интернете или адрес страницы..." />
    </div>

    <div class="speed-dial-tiles-grid">
      <a class="tile-card" data-url="https://www.google.com">
        <div class="tile-icon-box" style="background: rgba(234, 67, 53, 0.12); color: #ea4335;">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor">
            <path d="M12.48 10.92v3.28h7.84c-.24 1.84-.853 3.187-1.787 4.133-1.147 1.147-2.933 2.4-6.053 2.4-4.827 0-8.6-3.893-8.6-8.72s3.773-8.72 8.6-8.72c2.6 0 4.507 1.027 5.907 2.347l2.307-2.307C18.747 1.44 16.133 0 12.48 0 5.867 0 .307 5.387.307 12s5.56 12 12.173 12c3.573 0 6.267-1.173 8.373-3.36 2.16-2.16 2.84-5.213 2.84-7.667 0-.76-.053-1.467-.173-2.053H12.48z"/>
          </svg>
        </div>
        <span class="tile-name">Google</span>
      </a>

      <a class="tile-card" data-url="https://www.youtube.com">
        <div class="tile-icon-box" style="background: rgba(255, 0, 0, 0.12); color: #ff0000;">
          <svg width="22" height="22" viewBox="0 0 24 24" fill="currentColor">
            <path d="M23.498 6.186a3.016 3.016 0 0 0-2.122-2.136C19.505 3.545 12 3.545 12 3.545s-7.505 0-9.377.505A3.017 3.017 0 0 0 .502 6.186C0 8.07 0 12 0 12s0 3.93.502 5.814a3.016 3.016 0 0 0 2.122 2.136c1.871.505 9.376.505 9.376.505s7.505 0 9.377-.505a3.015 3.015 0 0 0 2.122-2.136C24 15.93 24 12 24 12s0-3.93-.502-5.814zM9.545 15.568V8.432L15.818 12l-6.273 3.568z"/>
          </svg>
        </div>
        <span class="tile-name">YouTube</span>
      </a>

      <a class="tile-card" data-url="https://github.com">
        <div class="tile-icon-box" style="background: rgba(255, 255, 255, 0.1); color: #ffffff;">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor">
            <path d="M12 0C5.37 0 0 5.37 0 12c0 5.31 3.435 9.795 8.205 11.385.6.105.825-.255.825-.57 0-.285-.015-1.23-.015-2.235-3.015.555-3.795-.735-4.035-1.41-.135-.345-.72-1.41-1.23-1.695-.42-.225-1.02-.78-.015-.795.945-.015 1.62.87 1.845 1.23 1.08 1.815 2.805 1.305 3.495.99.105-.78.42-1.305.765-1.605-2.67-.3-5.46-1.335-5.46-5.925 0-1.305.465-2.385 1.23-3.225-.12-.3-.54-1.53.12-3.18 0 0 1.005-.315 3.3 1.23.96-.27 1.98-.405 3-.405s2.04.135 3 .405c2.295-1.56 3.3-1.23 3.3-1.23.66 1.65.24 2.88.12 3.18.765.84 1.23 1.905 1.23 3.225 0 4.605-2.805 5.625-5.475 5.925.435.375.81 1.095.81 2.22 0 1.605-.015 2.895-.015 3.3 0 .315.225.69.825.57A12.02 12.02 0 0024 12c0-6.63-5.37-12-12-12z"/>
          </svg>
        </div>
        <span class="tile-name">GitHub</span>
      </a>

      <a class="tile-card" data-url="https://ya.ru">
        <div class="tile-icon-box" style="background: rgba(252, 63, 29, 0.12); color: #fc3f1d;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor">
            <path d="M14.7 0c-3.1 0-5.7 2.2-6.5 5.1L5.9 14h3.6l1.3-4.5h2.4l1.3 4.5h3.6L14.7 0zm-.9 7.4h-2.1l1.1-4.2 1 4.2zm-1.8 8.1l-1.3 4.5H7.1l3.5-12h3.6l-3.5 12h1.3z"/>
          </svg>
        </div>
        <span class="tile-name">Яндекс</span>
      </a>

      <a class="tile-card" data-url="https://web.telegram.org">
        <div class="tile-icon-box" style="background: rgba(36, 161, 222, 0.12); color: #24A1DE;">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor">
            <path d="M11.944 0A12 12 0 0 0 0 12a12 12 0 0 0 12 12 12 12 0 0 0 12-12A12 12 0 0 0 12 0a12 12 0 0 0-.056 0zm4.962 7.224c.1-.002.321.023.465.14a.506.506 0 0 1 .171.325c.016.093.036.306.02.472-.18 1.898-.962 6.502-1.36 8.627-.168.9-.499 1.201-.82 1.23-.696.065-1.225-.46-1.9-.902-1.056-.693-1.653-1.124-2.678-1.8-1.185-.78-.417-1.21.258-1.91.177-.184 3.247-2.977 3.307-3.23.007-.032.014-.15-.056-.212s-.174-.041-.249-.024c-.106.024-1.793 1.14-5.061 3.345-.48.33-.913.49-1.302.48-.428-.008-1.252-.241-1.865-.44-.752-.245-1.349-.374-1.297-.789.027-.216.325-.437.893-.663 3.498-1.524 5.83-2.529 6.998-3.014 3.332-1.386 4.025-1.627 4.476-1.635z"/>
          </svg>
        </div>
        <span class="tile-name">Telegram</span>
      </a>

      <a class="tile-card" data-url="https://chatgpt.com">
        <div class="tile-icon-box" style="background: rgba(16, 163, 127, 0.12); color: #10a37f;">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor">
            <path d="M22.282 9.821a5.985 5.985 0 0 0-.516-4.91 6.046 6.046 0 0 0-6.51-2.9A6.065 6.065 0 0 0 4.981 4.18a5.985 5.985 0 0 0-3.998 2.9 6.046 6.046 0 0 0 .743 7.097 5.98 5.98 0 0 0 .51 4.911 6.051 6.051 0 0 0 6.515 2.9A5.985 5.985 0 0 0 13.26 24a6.056 6.056 0 0 0 5.772-4.206 5.99 5.99 0 0 0 3.997-2.9 6.056 6.056 0 0 0-.747-7.073zM13.26 22.43a4.476 4.476 0 0 1-2.876-1.04l.141-.081 4.779-2.758a.795.795 0 0 0 .392-.681v-6.737l2.02 1.168a.071.071 0 0 1 .038.052v5.583a4.504 4.504 0 0 1-4.494 4.494zM3.6 18.304a4.47 4.47 0 0 1-.535-3.014l.142.085 4.783 2.759a.771.771 0 0 0 .78 0l5.843-3.369v2.332a.08.08 0 0 1-.033.062L9.74 19.95a4.5 4.5 0 0 1-6.14-1.646zm-1.62-8.665a4.474 4.474 0 0 1 2.341-1.975v5.71a.79.79 0 0 0 .392.684l5.836 3.372-2.02 1.168a.08.08 0 0 1-.07.01L3.6 15.75a4.498 4.498 0 0 1-1.62-6.111zm15.78 2.827l-5.843-3.37 2.02-1.168a.08.08 0 0 1 .07-.01l4.857 2.848a4.5 4.5 0 0 1-.711 8.04v-5.656a.79.79 0 0 0-.393-.684zm2.015-3.473l-.142-.086-4.779-2.758a.776.776 0 0 0-.78 0L8.231 9.518V7.186a.08.08 0 0 1 .033-.062l4.84-2.848a4.5 4.5 0 0 1 6.671 4.512zM10.74 13.52l-2.61-1.506 2.61-1.507 2.61 1.507-2.61 1.506z"/>
          </svg>
        </div>
        <span class="tile-name">ChatGPT</span>
      </a>

      <a class="tile-card" data-url="https://www.reddit.com">
        <div class="tile-icon-box" style="background: rgba(255, 69, 0, 0.12); color: #ff4500;">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor">
            <path d="M12 0A12 12 0 0 0 0 12a12 12 0 0 0 12 12 12 12 0 0 0 12-12A12 12 0 0 0 12 0zm5.01 4.744c.688 0 1.25.561 1.25 1.249a1.25 1.25 0 0 1-2.498.056l-2.597-.547-.8 3.747c1.824.07 3.48.632 4.674 1.488.308-.309.73-.491 1.207-.491.968 0 1.754.786 1.754 1.754 0 .716-.435 1.333-1.01 1.614a3.111 3.111 0 0 1 .042.52c0 2.694-3.13 4.87-7.004 4.87-3.874 0-7.004-2.176-7.004-4.87 0-.183.015-.366.043-.534A1.748 1.748 0 0 1 4.028 12c0-.968.786-1.754 1.754-1.754.463 0 .898.196 1.207.49 1.207-.883 2.878-1.43 4.744-1.487l.885-4.182a.342.342 0 0 1 .14-.197.35.35 0 0 1 .238-.042l2.906.617a1.214 1.214 0 0 1 1.108-.701zM9.25 12C8.561 12 8 12.562 8 13.25c0 .687.561 1.248 1.25 1.248.687 0 1.248-.561 1.248-1.249 0-.688-.561-1.249-1.249-1.249zm5.5 0c-.687 0-1.248.561-1.248 1.25 0 .687.561 1.248 1.249 1.248.688 0 1.249-.561 1.249-1.249 0-.687-.562-1.249-1.25-1.249zm-5.466 3.99a.327.327 0 0 0-.231.094.33.33 0 0 0 0 .463c.842.842 2.484.913 2.961.913.477 0 2.105-.056 2.961-.913a.361.361 0 0 0 .029-.463.33.33 0 0 0-.464 0c-.547.533-1.684.73-2.512.73-.828 0-1.979-.197-2.512-.73a.326.326 0 0 0-.232-.095z"/>
          </svg>
        </div>
        <span class="tile-name">Reddit</span>
      </a>

      <a class="tile-card" data-url="https://ru.wikipedia.org">
        <div class="tile-icon-box" style="background: rgba(255, 255, 255, 0.1); color: #ffffff;">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor">
            <path d="M12.09 13.124l2.678-7.922h1.996l3.642 10.74h-1.968l-.89-2.738h-3.626l-.88 2.738h-1.84l2.678-7.922zm2.08-1.57h2.71l-1.34-4.228-1.37 4.228zM3.593 5.202h2.24l3.128 9.385 3.003-9.385h1.964l-4.148 12.74H7.817L3.593 5.202z"/>
          </svg>
        </div>
        <span class="tile-name">Wikipedia</span>
      </a>
    </div>
  `;

  // Start clock
  const clockEl = div.querySelector(`#speed-dial-clock-${tabId}`);
  updateSpeedDialClock(clockEl);
  const clockInterval = setInterval(() => {
    if (document.contains(clockEl)) {
      updateSpeedDialClock(clockEl);
    } else {
      clearInterval(clockInterval);
    }
  }, 1000);

  // 3D Tilt Effect on mousemove for shortcut cards
  div.querySelectorAll('.tile-card').forEach((tile) => {
    tile.addEventListener('mousemove', (e) => {
      const rect = tile.getBoundingClientRect();
      const x = e.clientX - rect.left - rect.width / 2;
      const y = e.clientY - rect.top - rect.height / 2;
      tile.style.transform = `perspective(500px) rotateX(${-y / 5}deg) rotateY(${x / 5}deg) translateY(-6px) scale(1.05)`;
    });

    tile.addEventListener('mouseleave', () => {
      tile.style.transform = '';
    });

    tile.addEventListener('click', (e) => {
      e.preventDefault();
      const targetUrl = tile.getAttribute('data-url');
      navigateTo(tabId, targetUrl);
    });
  });

  const searchInput = div.querySelector('.speed-dial-search-input');
  searchInput.addEventListener('keydown', (e) => {
    if (e.key === 'Enter') {
      navigateTo(tabId, searchInput.value);
    }
  });

  return div;
}

// Create Tab
function createTab(initialUrl = '', initialTitle = 'Новая вкладка', isSpeedDialParam = null, initialFavicon = null) {
  const tabId = ++tabCounter;
  const isSpeedDial = isSpeedDialParam !== null ? isSpeedDialParam : (!initialUrl || initialUrl === 'about:blank');

  const tabObj = {
    id: tabId,
    title: initialTitle,
    url: initialUrl,
    favicon: initialFavicon,
    isLoading: false,
    canGoBack: false,
    canGoForward: false,
    isSpeedDial: isSpeedDial,
  };
  tabs.push(tabObj);

  // DOM Tab Item
  const tabEl = document.createElement('div');
  tabEl.className = 'tab';
  tabEl.id = `tab-${tabId}`;
  tabEl.innerHTML = `
    <div class="tab-favicon">
      ${tabObj.favicon 
        ? `<img src="${tabObj.favicon}" onerror="this.style.display='none'" />`
        : `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
             <circle cx="12" cy="12" r="10"></circle>
             <line x1="2" y1="12" x2="22" y2="12"></line>
             <path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1 4-10z"></path>
           </svg>`
      }
    </div>
    <span class="tab-title">${tabObj.title}</span>
    <button class="tab-close-btn" title="Закрыть (Ctrl+W)">
      <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
        <line x1="18" y1="6" x2="6" y2="18"></line>
        <line x1="6" y1="6" x2="18" y2="18"></line>
      </svg>
    </button>
  `;

  tabEl.addEventListener('click', (e) => {
    if (e.target.closest('.tab-close-btn')) {
      e.stopPropagation();
      closeTab(tabId);
    } else {
      activateTab(tabId);
    }
  });

  tabEl.addEventListener('auxclick', (e) => {
    if (e.button === 1) {
      e.preventDefault();
      closeTab(tabId);
    }
  });

  tabsList.appendChild(tabEl);

  // Speed Dial
  const speedDial = createSpeedDialElement(tabId);
  webviewsContainer.appendChild(speedDial);

  // Webview
  const webview = document.createElement('webview');
  webview.id = `webview-${tabId}`;
  webview.setAttribute('autosize', 'on');
  webview.setAttribute('allowpopups', 'on');

  if (initialUrl && !isSpeedDial && initialUrl !== 'about:blank') {
    webview.src = formatInputToUrl(initialUrl);
    speedDial.style.display = 'none';
  } else {
    webview.style.display = 'none';
  }

  // Webview Events
  webview.addEventListener('did-start-loading', () => {
    tabObj.isLoading = true;
    if (activeTabId === tabId) {
      loadingBar.classList.add('active');
      reloadIcon.classList.add('rotating');
      reloadIcon.classList.add('hidden');
      stopIcon.classList.remove('hidden');
    }
  });

  webview.addEventListener('did-stop-loading', () => {
    tabObj.isLoading = false;
    tabObj.canGoBack = webview.canGoBack();
    tabObj.canGoForward = webview.canGoForward();

    if (activeTabId === tabId) {
      loadingBar.classList.remove('active');
      reloadIcon.classList.remove('rotating');
      reloadIcon.classList.remove('hidden');
      stopIcon.classList.add('hidden');
      updateNavButtons();
    }
    saveSession();
  });

  webview.addEventListener('page-title-updated', (e) => {
    if (e.title && !tabObj.isSpeedDial) {
      tabObj.title = e.title;
      const titleSpan = tabEl.querySelector('.tab-title');
      if (titleSpan) titleSpan.textContent = e.title;

      if (activeTabId === tabId) {
        updateOmniboxDisplay(tabObj);
      }

      const currentUrl = webview.getURL();
      if (currentUrl && !currentUrl.startsWith('about:')) {
        historyLog.unshift({
          title: e.title,
          url: currentUrl,
          time: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
        });
        saveHistory();
      }
      saveSession();
    }
  });

  webview.addEventListener('page-favicon-updated', (e) => {
    if (e.favicons && e.favicons.length > 0 && !tabObj.isSpeedDial) {
      tabObj.favicon = e.favicons[0];
      const faviconDiv = tabEl.querySelector('.tab-favicon');
      if (faviconDiv) {
        faviconDiv.innerHTML = `<img src="${e.favicons[0]}" onerror="this.style.display='none'" />`;
      }
      saveSession();
    }
  });

  webview.addEventListener('did-navigate', (e) => {
    tabObj.url = e.url;
    if (activeTabId === tabId) {
      updateOmniboxDisplay(tabObj);
      updateBookmarkIcon(e.url);
    }
    saveSession();
  });

  webview.addEventListener('did-navigate-in-page', (e) => {
    tabObj.url = e.url;
    if (activeTabId === tabId) {
      updateOmniboxDisplay(tabObj);
      updateBookmarkIcon(e.url);
    }
    saveSession();
  });

  webview.addEventListener('new-window', (e) => {
    createTab(e.url);
  });

  webviewsContainer.appendChild(webview);

  activateTab(tabId);
  saveSession();
}

// Activate Tab
function activateTab(tabId) {
  activeTabId = tabId;
  const tab = tabs.find(t => t.id === tabId);
  if (!tab) return;

  document.querySelectorAll('.tab').forEach(el => {
    el.classList.toggle('active', el.id === `tab-${tabId}`);
  });

  tabs.forEach(t => {
    const wv = document.getElementById(`webview-${t.id}`);
    const sd = document.getElementById(`speed-dial-${t.id}`);

    if (t.id === tabId) {
      if (t.isSpeedDial) {
        if (sd) sd.style.display = 'flex';
        if (wv) wv.style.display = 'none';
        updateOmniboxDisplay(t);
      } else {
        if (sd) sd.style.display = 'none';
        if (wv) {
          wv.style.display = 'flex';
          updateOmniboxDisplay(t);
          updateBookmarkIcon(wv.getURL() || t.url);
        }
      }
    } else {
      if (sd) sd.style.display = 'none';
      if (wv) wv.style.display = 'none';
    }
  });

  updateNavButtons();
  if (tab.isLoading) {
    loadingBar.classList.add('active');
    reloadIcon.classList.add('rotating');
    reloadIcon.classList.add('hidden');
    stopIcon.classList.remove('hidden');
  } else {
    loadingBar.classList.remove('active');
    reloadIcon.classList.remove('rotating');
    reloadIcon.classList.remove('hidden');
    stopIcon.classList.add('hidden');
  }

  saveSession();
}

// Close Tab
function closeTab(tabId) {
  const index = tabs.findIndex(t => t.id === tabId);
  if (index === -1) return;

  const tabEl = document.getElementById(`tab-${tabId}`);
  const webview = document.getElementById(`webview-${tabId}`);
  const speedDial = document.getElementById(`speed-dial-${tabId}`);

  // Tab close animation
  if (tabEl) {
    tabEl.style.transition = 'all 0.2s cubic-bezier(0.4, 0, 0.2, 1)';
    tabEl.style.transform = 'scale(0.8)';
    tabEl.style.opacity = '0';
    tabEl.style.width = '0px';
    tabEl.style.minWidth = '0px';
    tabEl.style.margin = '0';
    tabEl.style.padding = '0';
    setTimeout(() => {
      tabEl.remove();
    }, 180);
  }
  if (webview) webview.remove();
  if (speedDial) speedDial.remove();

  tabs.splice(index, 1);

  if (tabs.length === 0) {
    createTab();
  } else if (activeTabId === tabId) {
    const nextTab = tabs[index] || tabs[index - 1];
    activateTab(nextTab.id);
  }

  saveSession();
}

// Navigate
function navigateTo(tabId, queryOrUrl) {
  const tab = tabs.find(t => t.id === tabId);
  if (!tab) return;

  const finalUrl = formatInputToUrl(queryOrUrl);
  tab.url = finalUrl;
  tab.isSpeedDial = false;

  const speedDial = document.getElementById(`speed-dial-${tabId}`);
  const webview = document.getElementById(`webview-${tabId}`);

  if (speedDial) speedDial.style.display = 'none';
  if (webview) {
    webview.style.display = 'flex';
    webview.src = finalUrl;
  }

  updateOmniboxDisplay(tab);
  updateBookmarkIcon(finalUrl);
  saveSession();
}

function updateNavButtons() {
  const activeTab = tabs.find(t => t.id === activeTabId);
  const webview = document.getElementById(`webview-${activeTabId}`);

  if (activeTab && webview && !activeTab.isSpeedDial) {
    btnBack.disabled = !webview.canGoBack();
    btnForward.disabled = !webview.canGoForward();
  } else {
    btnBack.disabled = true;
    btnForward.disabled = true;
  }
}

function updateBookmarkIcon(url) {
  const isBookmarked = bookmarks.some(b => b.url === url);
  if (isBookmarked) {
    btnBookmark.style.color = '#eab308';
    btnBookmark.querySelector('polygon').setAttribute('fill', '#eab308');
  } else {
    btnBookmark.style.color = 'var(--text-muted)';
    btnBookmark.querySelector('polygon').setAttribute('fill', 'none');
  }
}

// Event Listeners: Navigation
btnNewTab.addEventListener('click', () => createTab());

btnBack.addEventListener('click', () => {
  const wv = document.getElementById(`webview-${activeTabId}`);
  if (wv && wv.canGoBack()) wv.goBack();
});

btnForward.addEventListener('click', () => {
  const wv = document.getElementById(`webview-${activeTabId}`);
  if (wv && wv.canGoForward()) wv.goForward();
});

btnReload.addEventListener('click', () => {
  const tab = tabs.find(t => t.id === activeTabId);
  const wv = document.getElementById(`webview-${activeTabId}`);
  if (!tab || !wv) return;

  if (tab.isLoading) {
    wv.stop();
  } else if (!tab.isSpeedDial) {
    reloadIcon.classList.add('rotating');
    wv.reload();
  }
});

btnHome.addEventListener('click', () => {
  const tab = tabs.find(t => t.id === activeTabId);
  if (!tab) return;

  tab.isSpeedDial = true;
  tab.title = 'Новая вкладка';
  const tabEl = document.getElementById(`tab-${tab.id}`);
  if (tabEl) {
    tabEl.querySelector('.tab-title').textContent = tab.title;
  }

  const sd = document.getElementById(`speed-dial-${tab.id}`);
  const wv = document.getElementById(`webview-${tab.id}`);
  if (sd) sd.style.display = 'flex';
  if (wv) wv.style.display = 'none';

  updateOmniboxDisplay(tab);
  updateNavButtons();
  saveSession();
});

// Omnibox Navigation Submit
addressBar.addEventListener('keydown', (e) => {
  if (e.key === 'Enter') {
    navigateTo(activeTabId, addressBar.value);
    addressBar.blur();
  }
});

addressBar.addEventListener('focus', () => {
  addressBar.select();
});

// Bookmark Click
btnBookmark.addEventListener('click', () => {
  const tab = tabs.find(t => t.id === activeTabId);
  const wv = document.getElementById(`webview-${activeTabId}`);
  if (!tab || !wv || tab.isSpeedDial) return;

  const url = wv.getURL();
  const title = wv.getTitle() || tab.title || url;

  const existingIndex = bookmarks.findIndex(b => b.url === url);
  if (existingIndex > -1) {
    bookmarks.splice(existingIndex, 1);
    showToast('Закладка удалена');
  } else {
    bookmarks.push({ title, url });
    // Star pop animation
    const star = document.getElementById('star-svg');
    if (star) {
      star.style.transform = 'scale(1.4) rotate(15deg)';
      setTimeout(() => { star.style.transform = ''; }, 200);
    }
    showToast('Добавлено в закладки');
  }

  saveBookmarks();
  updateBookmarkIcon(url);
  if (!sidePanel.classList.contains('hidden') && sidePanelTitle.textContent === 'Закладки') {
    renderBookmarksPanel();
  }
});

// Bookmarks / History Side Panel
function openSidePanel(title, renderContent) {
  if (!sidePanel.classList.contains('hidden') && sidePanelTitle.textContent === title) {
    sidePanel.classList.add('hidden');
    return;
  }
  sidePanelTitle.textContent = title;
  renderContent();
  sidePanel.classList.remove('hidden');
}

function renderBookmarksPanel() {
  sidePanelContent.innerHTML = '';
  if (bookmarks.length === 0) {
    sidePanelContent.innerHTML = '<p style="color: var(--text-muted); font-size: 13px; text-align: center; padding-top: 24px;">Закладок пока нет.<br>Нажмите на значок закладки в адресной строке.</p>';
    return;
  }

  bookmarks.forEach((bm, i) => {
    const item = document.createElement('div');
    item.className = 'panel-item';
    item.innerHTML = `
      <span class="panel-item-text" title="${bm.url}">${bm.title}</span>
      <button class="panel-remove-btn" title="Удалить">
        <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
          <line x1="18" y1="6" x2="6" y2="18"></line>
          <line x1="6" y1="6" x2="18" y2="18"></line>
        </svg>
      </button>
    `;
    item.addEventListener('click', (e) => {
      if (e.target.closest('.panel-remove-btn')) {
        e.stopPropagation();
        bookmarks.splice(i, 1);
        saveBookmarks();
        renderBookmarksPanel();
        updateBookmarkIcon(addressBar.value);
        showToast('Закладка удалена');
      } else {
        navigateTo(activeTabId, bm.url);
        sidePanel.classList.add('hidden');
      }
    });
    sidePanelContent.appendChild(item);
  });
}

function renderHistoryPanel() {
  sidePanelContent.innerHTML = '';
  if (historyLog.length === 0) {
    sidePanelContent.innerHTML = '<p style="color: var(--text-muted); font-size: 13px; text-align: center; padding-top: 24px;">История посещений пуста.</p>';
    return;
  }

  historyLog.slice(0, 50).forEach((itemData) => {
    const item = document.createElement('div');
    item.className = 'panel-item';
    item.innerHTML = `
      <span class="panel-item-text" title="${itemData.url}">${itemData.title || itemData.url}</span>
      <small style="color: var(--text-muted); margin-left: 8px;">${itemData.time}</small>
    `;
    item.addEventListener('click', () => {
      navigateTo(activeTabId, itemData.url);
      sidePanel.classList.add('hidden');
    });
    sidePanelContent.appendChild(item);
  });
}

btnBookmarksPanel.addEventListener('click', () => openSidePanel('Закладки', renderBookmarksPanel));
btnHistoryPanel.addEventListener('click', () => openSidePanel('История', renderHistoryPanel));
btnClosePanel.addEventListener('click', () => sidePanel.classList.add('hidden'));

// DevTools
btnDevtools.addEventListener('click', () => {
  const wv = document.getElementById(`webview-${activeTabId}`);
  if (wv) {
    if (wv.isDevToolsOpened()) {
      wv.closeDevTools();
    } else {
      wv.openDevTools();
    }
  }
});

// Keyboard Shortcuts
window.addEventListener('keydown', (e) => {
  if (e.ctrlKey && e.key.toLowerCase() === 't') {
    e.preventDefault();
    createTab();
  }
  if (e.ctrlKey && e.key.toLowerCase() === 'w') {
    e.preventDefault();
    if (activeTabId) closeTab(activeTabId);
  }
  if ((e.ctrlKey && e.key.toLowerCase() === 'l') || (e.altKey && e.key.toLowerCase() === 'd')) {
    e.preventDefault();
    addressBar.focus();
    addressBar.select();
  }
  if ((e.ctrlKey && e.key.toLowerCase() === 'r') || e.key === 'F5') {
    e.preventDefault();
    btnReload.click();
  }
  if (e.altKey && e.key === 'ArrowLeft') {
    e.preventDefault();
    btnBack.click();
  }
  if (e.altKey && e.key === 'ArrowRight') {
    e.preventDefault();
    btnForward.click();
  }
  if (e.key === 'F12') {
    e.preventDefault();
    btnDevtools.click();
  }
});

// Startup: Restore persistent session from physical disk or create initial tab
const restored = restoreSession();
if (!restored) {
  createTab();
}

/* Cú Nhỏ — Progressive Web App (iPad & iPhone Safari Friendly)
 * Dual-tone UI: Clean Parent Controls + Warm Pastel Kid Screen
 * Guarantees: sessionLimit <= dailyLimit, sum(sessions today) <= dailyLimit
 */

(() => {
  'use strict';

  const STORAGE_KEY = 'cunho.pwa.state.v1';

  const PRESET_APPS = [
    { name: 'YouTube Kids', icon: '📺', color: '#EF4444', daily: 45, session: 15 },
    { name: 'Duolingo', icon: '🦉', color: '#22C55E', daily: 30, session: 15 },
    { name: 'Monkey Junior', icon: '🐵', color: '#F59E0B', daily: 30, session: 15 },
    { name: 'Khan Academy Kids', icon: '🐻', color: '#0EA5E9', daily: 35, session: 15 },
    { name: 'YouTube', icon: '▶️', color: '#DC2626', daily: 40, session: 15 },
    { name: 'Roblox', icon: '🎮', color: '#6366F1', daily: 45, session: 15 },
    { name: 'Minecraft', icon: '🧱', color: '#10B981', daily: 45, session: 20 },
    { name: 'Safari', icon: '🧭', color: '#3B82F6', daily: 30, session: 15 },
    { name: 'Netflix', icon: '🎬', color: '#E11D48', daily: 60, session: 30 },
    { name: 'Trò chơi khác', icon: '✨', color: '#EC4899', daily: 30, session: 15 }
  ];

  const VIDEO_CATEGORIES = ['Tất cả', 'Hoạt hình', 'Tiếng Anh', 'Nhạc thiếu nhi', 'Học vui'];

  function defaultSafeVideos() {
    return [
      { id: 'v-twinkle', title: 'Twinkle Twinkle Little Star — Super Simple Songs', videoId: 'yCjJyiqpAuU', playlistId: '', category: 'Tiếng Anh' },
      { id: 'v-num1', title: 'Numberblocks: Học Đếm Số & Màu Sắc 123', videoId: 'BMNcUY7NMVM', playlistId: '', category: 'Học vui' },
      { id: 'v-peppa', title: 'Peppa Pig: Chuyến đi Công viên Khủng long', videoId: 'Ws2NXmtp61Y', playlistId: '', category: 'Hoạt hình' },
      { id: 'v-bongbong', title: 'Bống Bống Bang Bang — Bé Bào Ngư', videoId: 'GhZML0HSli8', playlistId: '', category: 'Nhạc thiếu nhi' },
      { id: 'v-motconvit', title: 'Một Con Vịt — Liên khúc Nhạc Thiếu Nhi Vui Nhộn', videoId: '5gBRJd1Qw2I', playlistId: '', category: 'Nhạc thiếu nhi' },
      { id: 'v-numone', title: 'Numberblocks: Tập 1 — Làm quen số 1 (Tiếng Anh)', videoId: 'jVeYnCehEFE', playlistId: '', category: 'Học vui' }
    ];
  }

  function parseYouTubeInput(rawInput) {
    const trimmed = String(rawInput || '').trim();
    if (!trimmed) return null;
    if (/^[a-zA-Z0-9_-]{11}$/.test(trimmed)) {
      return { videoId: trimmed, playlistId: '' };
    }
    try {
      const normalized = /^https?:\/\//i.test(trimmed) ? trimmed : 'https://' + trimmed;
      const u = new URL(normalized);
      let videoId = '';
      let playlistId = u.searchParams.get('list') || '';
      if (u.hostname.includes('youtu.be')) {
        videoId = u.pathname.replace(/^\/+/, '').split('/')[0] || '';
      } else if (u.searchParams.get('v')) {
        videoId = u.searchParams.get('v');
      } else if (u.pathname.includes('/shorts/')) {
        videoId = u.pathname.split('/shorts/')[1]?.split(/[/?]/)[0] || '';
      } else if (u.pathname.includes('/embed/')) {
        videoId = u.pathname.split('/embed/')[1]?.split(/[/?]/)[0] || '';
      }
      videoId = videoId.replace(/[^a-zA-Z0-9_-]/g, '');
      playlistId = playlistId.replace(/[^a-zA-Z0-9_-]/g, '');
      if (videoId.length === 11 || playlistId.length >= 10) {
        return { videoId: videoId.length === 11 ? videoId : '', playlistId };
      }
    } catch { /* fallback */ }
    return null;
  }

  function videoThumbnailUrl(v) {
    if (v.videoId) return `https://i.ytimg.com/vi/${v.videoId}/hqdefault.jpg`;
    return '';
  }

  function videoEmbedUrl(v) {
    const base = 'https://www.youtube-nocookie.com/embed/';
    const originParam = window.location.protocol === 'https:' ? `&origin=${encodeURIComponent(window.location.origin)}` : '';
    const qs = `autoplay=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1${originParam}`;
    if (v.videoId && v.playlistId) return `${base}${v.videoId}?list=${v.playlistId}&${qs}`;
    if (v.videoId) return `${base}${v.videoId}?${qs}`;
    if (v.playlistId) return `${base}videoseries?list=${v.playlistId}&${qs}`;
    return '';
  }

  const ICON_CHOICES = ['📺', '▶️', '🦉', '🐵', '🐻', '🎮', '🧱', '🎵', '🧭', '🎬', '🎨', '📚', '🧩', '✨'];
  const COLOR_CHOICES = ['#EF4444', '#6366F1', '#10B981', '#F59E0B', '#EC4899', '#3B82F6', '#8B5CF6', '#14B8A6'];

  const CHIME_OPTIONS = [
    { id: 'gentle_windchime', title: 'Chuông gió dịu nhẹ', icon: '🎐' },
    { id: 'gentle_kalimba', title: 'Đàn Kalimba ấm áp', icon: '🎶' },
    { id: 'gentle_lullaby', title: 'Hộp nhạc ru ngủ', icon: '🌙' }
  ];

  // ---------- Helpers ----------
  function uid() {
    if (window.crypto && crypto.randomUUID) return crypto.randomUUID();
    return 'id-' + Math.random().toString(36).slice(2, 11) + '-' + Date.now().toString(36);
  }

  function simpleHashPin(pin) {
    // Deterministic salted hash for 4-digit parent PIN (works offline + HTTP/HTTPS)
    const str = 'CuNho.ParentPin.v1::' + String(pin);
    let h1 = 0xdeadbeef, h2 = 0x41c6ce57;
    for (let i = 0; i < str.length; i++) {
      const ch = str.charCodeAt(i);
      h1 = Math.imul(h1 ^ ch, 2654435761);
      h2 = Math.imul(h2 ^ ch, 1597334677);
    }
    h1 = Math.imul(h1 ^ (h1 >>> 16), 2246822507) ^ Math.imul(h2 ^ (h2 >>> 13), 3266489909);
    h2 = Math.imul(h2 ^ (h2 >>> 16), 2246822507) ^ Math.imul(h1 ^ (h1 >>> 13), 3266489909);
    return (4294967296 * (2097151 & h2) + (h1 >>> 0)).toString(16);
  }

  function dateKey(date = new Date()) {
    const y = date.getFullYear();
    const m = String(date.getMonth() + 1).padStart(2, '0');
    const d = String(date.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  }

  function last7DateKeys() {
    const keys = [];
    const now = new Date();
    for (let i = 6; i >= 0; i--) {
      const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() - i);
      keys.push(dateKey(d));
    }
    return keys;
  }

  function shortWeekdayVi(key) {
    if (key === dateKey(new Date())) return 'H.nay';
    const [y, m, d] = key.split('-').map(Number);
    const dt = new Date(y, m - 1, d);
    return ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'][dt.getDay()];
  }

  function escapeHtml(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function formatDuration(sec) {
    const safe = Math.max(0, Math.floor(sec));
    const h = Math.floor(safe / 3600);
    const m = Math.floor((safe % 3600) / 60);
    const s = safe % 60;
    if (h > 0) return `${h}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
    return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
  }

  function formatMinutesText(sec) {
    const safe = Math.max(0, Math.floor(sec));
    const mins = Math.floor(safe / 60);
    if (mins >= 60) {
      const h = Math.floor(mins / 60);
      const m = mins % 60;
      return m === 0 ? `${h} giờ` : `${h}g ${m}p`;
    }
    if (mins === 0 && safe > 0) return '< 1 phút';
    return `${mins} phút`;
  }

  function budgetSummaryText(daily, session) {
    const s = Math.max(1, Math.min(session, daily));
    const full = Math.floor(daily / s);
    const rem = daily % s;
    if (rem === 0) return `${full} phiên × ${s} phút = ${daily} phút/ngày`;
    return `${full} phiên ${s}p + 1 phiên ${rem}p = ${daily} phút/ngày`;
  }

  function hexToRgba(hex, alpha) {
    const clean = (hex || '#5558E8').replace('#', '');
    const n = parseInt(clean.length === 6 ? clean : '5558E8', 16);
    const r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255;
    return `rgba(${r}, ${g}, ${b}, ${alpha})`;
  }

  // ---------- Default State & Storage ----------
  function defaultState() {
    return {
      managedApps: [
        {
          id: uid(),
          name: 'YouTube Kids',
          icon: '📺',
          color: '#EF4444',
          dailyLimitMinutes: 45,
          sessionLimitMinutes: 15,
          isEnabled: true,
          isManuallyLocked: false,
          extraGrantedTodayMinutes: 0,
          extraGrantedDateKey: '',
          customGentleMessage: ''
        },
        {
          id: uid(),
          name: 'Duolingo',
          icon: '🦉',
          color: '#22C55E',
          dailyLimitMinutes: 30,
          sessionLimitMinutes: 15,
          isEnabled: true,
          isManuallyLocked: false,
          extraGrantedTodayMinutes: 0,
          extraGrantedDateKey: '',
          customGentleMessage: ''
        },
        {
          id: uid(),
          name: 'Monkey Junior',
          icon: '🐵',
          color: '#F59E0B',
          dailyLimitMinutes: 30,
          sessionLimitMinutes: 15,
          isEnabled: true,
          isManuallyLocked: false,
          extraGrantedTodayMinutes: 0,
          extraGrantedDateKey: '',
          customGentleMessage: ''
        }
      ],
      safeVideos: defaultSafeVideos(),
      settings: {
        hasCompletedOnboarding: false,
        childName: 'Bé Yêu',
        deviceMode: 'sharedWithParent', // 'sharedWithParent' | 'childOwnDevice'
        parentPinHash: simpleHashPin('1234'),
        requireAuthForSettings: true,
        globalDailyCapEnabled: true,
        globalDailyCapMinutes: 90,
        enableFiveMinuteWarning: true,
        enableOneMinuteWarning: true,
        enableGentleSound: true,
        selectedChime: 'gentle_windchime',
        shieldTitle: 'Mắt nghỉ ngơi thôi nào!',
        shieldSubtitle: 'Bé đã xem rất ngoan hôm nay. Hãy cất máy để nhận thêm 1 ngôi sao lấp lánh nhé!',
        autoAwardStarOnTime: true,
        dismissedInstallBanner: false
      },
      sessionLogs: [],
      activeSession: null,
      starState: {
        balance: 0,
        lifetimeEarned: 0,
        currentStreakDays: 0,
        lastEarnedDateKey: null,
        transactions: [],
        rewards: [
          { id: uid(), title: 'Chọn truyện đọc trước giờ ngủ', icon: '📚', starCost: 3, timesRedeemed: 0 },
          { id: uid(), title: 'Chọn món ăn yêu thích cuối tuần', icon: '🍽️', starCost: 5, timesRedeemed: 0 },
          { id: uid(), title: 'Đi công viên hoặc đạp xe', icon: '🚲', starCost: 8, timesRedeemed: 0 },
          { id: uid(), title: 'Chọn 1 món đồ chơi / sách mới', icon: '🎁', starCost: 12, timesRedeemed: 0 }
        ]
      }
    };
  }

  function loadState() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (!raw) return defaultState();
      const parsed = JSON.parse(raw);
      const def = defaultState();
      return {
        managedApps: Array.isArray(parsed.managedApps) ? parsed.managedApps : def.managedApps,
        safeVideos: Array.isArray(parsed.safeVideos) && parsed.safeVideos.length > 0 ? parsed.safeVideos : def.safeVideos,
        settings: Object.assign({}, def.settings, parsed.settings || {}),
        sessionLogs: Array.isArray(parsed.sessionLogs) ? parsed.sessionLogs : [],
        activeSession: parsed.activeSession || null,
        starState: Object.assign({}, def.starState, parsed.starState || {})
      };
    } catch {
      return defaultState();
    }
  }

  let state = loadState();
  function saveState() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch { /* ignore quota */ }
  }

  // ---------- UI Ephemeral State ----------
  const ui = {
    activeTab: 'theater', // theater | dashboard | apps | reports | settings
    theaterCategory: 'Tất cả',
    theaterVideo: null,
    resumeVideoAfterExtra: null,
    reportSubTab: 'stats',  // stats | stars
    weeklyBreakdown: false,
    onboardingStep: 0,
    onboardingDraft: {
      childName: '',
      deviceMode: 'sharedWithParent',
      pin: '',
      confirmPin: '',
      error: ''
    },
    settingsUnlocked: false,
    showKidTimer: false,
    shield: null, // { app, reason }
    modal: null   // { type: 'pin'|'appEditor'|'shortcuts'|'addReward'|'changePin'|'extraTime'|'addVideo', ... }
  };

  // ---------- Gentle Audio Engine (WAV + Web Audio fallback) ----------
  let audioCtx = null;
  function unlockAudio() {
    try {
      if (!audioCtx && (window.AudioContext || window.webkitAudioContext)) {
        audioCtx = new (window.AudioContext || window.webkitAudioContext)();
      }
      if (audioCtx && audioCtx.state === 'suspended') audioCtx.resume();
    } catch { /* ignore */ }
  }
  window.addEventListener('pointerdown', unlockAudio, { once: true });

  function playChime(chimeId) {
    const id = chimeId || state.settings.selectedChime || 'gentle_windchime';
    try {
      const audio = new Audio(`assets/sounds/${id}.wav`);
      audio.volume = 0.85;
      audio.play().catch(() => synthFallbackChime(id));
    } catch {
      synthFallbackChime(id);
    }
  }

  function synthFallbackChime(id) {
    try {
      unlockAudio();
      if (!audioCtx) return;
      const notes = id === 'gentle_lullaby'
        ? [659.25, 587.33, 523.25, 392.0, 523.25]
        : id === 'gentle_kalimba'
          ? [392.0, 493.88, 587.33, 783.99]
          : [523.25, 659.25, 783.99, 1046.5];
      const now = audioCtx.currentTime;
      notes.forEach((freq, idx) => {
        const osc = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        osc.type = 'sine';
        osc.frequency.value = freq;
        const t = now + idx * 0.25;
        gain.gain.setValueAtTime(0.001, t);
        gain.gain.linearRampToValueAtTime(0.16, t + 0.02);
        gain.gain.exponentialRampToValueAtTime(0.0008, t + 1.1);
        osc.connect(gain);
        gain.connect(audioCtx.destination);
        osc.start(t);
        osc.stop(t + 1.15);
      });
    } catch { /* ignore */ }
  }

  function sendWebNotification(title, body) {
    if (!('Notification' in window)) return;
    if (Notification.permission === 'granted') {
      try {
        new Notification(title, { body, icon: 'assets/icon-192.png', badge: 'assets/favicon-64.png' });
      } catch { /* iOS may require SW notification */ }
    }
  }

  // ---------- Toasts & Star Confetti ----------
  function showToast(emoji, text, duration = 4200) {
    const root = document.getElementById('toast-root');
    if (!root) return;
    const el = document.createElement('div');
    el.className = 'toast';
    el.innerHTML = `<span style="font-size:20px">${emoji}</span><span style="flex:1">${escapeHtml(text)}</span>`;
    root.appendChild(el);
    setTimeout(() => {
      el.style.opacity = '0';
      el.style.transition = 'opacity 0.25s ease';
      setTimeout(() => el.remove(), 260);
    }, duration);
  }

  function burstStarConfetti() {
    const emojis = ['⭐', '✨', '🌟', '💛', '🎉'];
    const cx = window.innerWidth / 2;
    const cy = window.innerHeight * 0.45;
    for (let i = 0; i < 18; i++) {
      const span = document.createElement('span');
      span.className = 'confetti-piece';
      span.textContent = emojis[i % emojis.length];
      span.style.left = `${cx}px`;
      span.style.top = `${cy}px`;
      const angle = (Math.PI * 2 * i) / 18 + (Math.random() - 0.5) * 0.4;
      const dist = 90 + Math.random() * 140;
      span.style.setProperty('--dx', `${Math.cos(angle) * dist}px`);
      span.style.setProperty('--dy', `${Math.sin(angle) * dist - 40}px`);
      document.body.appendChild(span);
      setTimeout(() => span.remove(), 1350);
    }
  }

  // ---------- Core Time Budget Logic (Session <= Daily Guarantee) ----------
  function effectiveDailyLimitMinutes(app, today = dateKey()) {
    const extra = app.extraGrantedDateKey === today ? (app.extraGrantedTodayMinutes || 0) : 0;
    return Math.max(1, app.dailyLimitMinutes) + Math.max(0, extra);
  }

  function clampedSessionLimitMinutes(app) {
    return Math.max(1, Math.min(app.sessionLimitMinutes, app.dailyLimitMinutes));
  }

  function activeElapsedSeconds(session, nowMs = Date.now()) {
    if (!session) return 0;
    const elapsed = Math.floor((nowMs - session.startedAtMs) / 1000);
    return Math.max(0, Math.min(session.allocatedSeconds, elapsed));
  }

  function activeRemainingSeconds(session, nowMs = Date.now()) {
    if (!session) return 0;
    return Math.max(0, Math.ceil((session.plannedEndAtMs - nowMs) / 1000));
  }

  function usedSecondsToday(appId, nowMs = Date.now()) {
    const today = dateKey(new Date(nowMs));
    let total = state.sessionLogs
      .filter((l) => l.appID === appId && l.dateKey === today)
      .reduce((acc, l) => acc + l.durationSeconds, 0);
    if (state.activeSession && state.activeSession.appID === appId && state.activeSession.dateKey === today) {
      total += activeElapsedSeconds(state.activeSession, nowMs);
    }
    return total;
  }

  function totalUsedSecondsToday(nowMs = Date.now()) {
    const today = dateKey(new Date(nowMs));
    let total = state.sessionLogs
      .filter((l) => l.dateKey === today)
      .reduce((acc, l) => acc + l.durationSeconds, 0);
    if (state.activeSession && state.activeSession.dateKey === today) {
      total += activeElapsedSeconds(state.activeSession, nowMs);
    }
    return total;
  }

  function remainingGlobalDailySeconds(nowMs = Date.now()) {
    if (!state.settings.globalDailyCapEnabled) return null;
    return Math.max(0, state.settings.globalDailyCapMinutes * 60 - totalUsedSecondsToday(nowMs));
  }

  function remainingDailySeconds(app, nowMs = Date.now()) {
    const today = dateKey(new Date(nowMs));
    const appCap = effectiveDailyLimitMinutes(app, today) * 60;
    const appLeft = Math.max(0, appCap - usedSecondsToday(app.id, nowMs));
    const globalLeft = remainingGlobalDailySeconds(nowMs);
    return globalLeft === null ? appLeft : Math.min(appLeft, globalLeft);
  }

  function nextSessionAllocationSeconds(app, nowMs = Date.now()) {
    const dailyLeft = remainingDailySeconds(app, nowMs);
    const sessionSec = clampedSessionLimitMinutes(app) * 60;
    return Math.max(0, Math.min(sessionSec, dailyLeft));
  }

  function blockReason(app, nowMs = Date.now()) {
    if (app.isManuallyLocked) return 'manuallyLocked';
    const today = dateKey(new Date(nowMs));
    const appLeft = Math.max(0, effectiveDailyLimitMinutes(app, today) * 60 - usedSecondsToday(app.id, nowMs));
    if (appLeft <= 0) return 'dailyLimitReached';
    const globalLeft = remainingGlobalDailySeconds(nowMs);
    if (globalLeft !== null && globalLeft <= 0) return 'globalDailyCapReached';
    return null;
  }

  function reasonBadgeText(reason) {
    switch (reason) {
      case 'manuallyLocked': return 'Đang tạm khóa nghỉ ngơi';
      case 'dailyLimitReached': return 'Đã đủ giờ hôm nay';
      case 'globalDailyCapReached': return 'Đã đủ tổng giờ trong ngày';
      default: return 'Hết giờ phiên này';
    }
  }

  // ---------- Star Rewards ----------
  function awardStars(count, reason, appName = null) {
    if (count <= 0) return;
    const s = state.starState;
    s.balance += count;
    s.lifetimeEarned += count;
    const today = dateKey();
    if (s.lastEarnedDateKey !== today) {
      const yesterday = new Date();
      yesterday.setDate(yesterday.getDate() - 1);
      if (s.lastEarnedDateKey === dateKey(yesterday)) {
        s.currentStreakDays += 1;
      } else {
        s.currentStreakDays = 1;
      }
      s.lastEarnedDateKey = today;
    }
    s.transactions.unshift({
      id: uid(),
      dateMs: Date.now(),
      delta: count,
      reason,
      appName
    });
    if (s.transactions.length > 120) s.transactions = s.transactions.slice(0, 120);
    saveState();
    burstStarConfetti();
    showToast('⭐', `+${count} ⭐ cho ${state.settings.childName}! ${reason}`);
  }

  // ---------- Session Lifecycle ----------
  function startOrCheckSession(app, openKidViewIfShared = false) {
    reconcileActiveSession();
    const nowMs = Date.now();

    if (state.activeSession && state.activeSession.appID === app.id && activeRemainingSeconds(state.activeSession, nowMs) > 0) {
      if (openKidViewIfShared) ui.showKidTimer = true;
      render();
      return 'alreadyRunning';
    }

    if (state.activeSession) {
      stopActiveSession(false, nowMs);
    }

    const reason = blockReason(app, nowMs);
    if (reason) {
      ui.shield = { app, reason };
      ui.showKidTimer = false;
      if (state.settings.enableGentleSound) playChime('gentle_lullaby');
      render();
      return 'blocked';
    }

    const allocatedSeconds = nextSessionAllocationSeconds(app, nowMs);
    if (allocatedSeconds <= 0) {
      ui.shield = { app, reason: 'dailyLimitReached' };
      render();
      return 'blocked';
    }

    state.activeSession = {
      id: uid(),
      appID: app.id,
      appName: app.name,
      icon: app.icon,
      color: app.color,
      startedAtMs: nowMs,
      plannedEndAtMs: nowMs + allocatedSeconds * 1000,
      allocatedSeconds,
      dateKey: dateKey(new Date(nowMs)),
      fiveMinWarned: allocatedSeconds <= 300,
      oneMinWarned: allocatedSeconds <= 60,
      requestedExtraTime: false
    };
    ui.shield = null;
    if (openKidViewIfShared && state.settings.deviceMode === 'sharedWithParent') {
      ui.showKidTimer = true;
    }
    saveState();
    showToast('🦉', `Bắt đầu phiên ${app.name} (${formatMinutesText(allocatedSeconds)}). Cú Nhỏ sẽ nhắc nhẹ bé!`);
    render();
    return 'started';
  }

  function stopActiveSession(awardStarIfEligible = false, nowMs = Date.now()) {
    const sess = state.activeSession;
    if (!sess) return;
    const elapsed = Math.max(1, activeElapsedSeconds(sess, nowMs));
    const remaining = activeRemainingSeconds(sess, nowMs);
    const eligible = awardStarIfEligible
      && state.settings.autoAwardStarOnTime
      && !sess.requestedExtraTime
      && (elapsed >= 60 || remaining <= 0);

    state.sessionLogs.unshift({
      id: uid(),
      appID: sess.appID,
      appName: sess.appName,
      startedAtMs: sess.startedAtMs,
      endedAtMs: nowMs,
      durationSeconds: elapsed,
      dateKey: sess.dateKey,
      stoppedOnTime: !sess.requestedExtraTime,
      earnedStar: eligible
    });
    if (state.sessionLogs.length > 400) state.sessionLogs = state.sessionLogs.slice(0, 400);

    state.activeSession = null;
    ui.showKidTimer = false;
    saveState();

    if (eligible) {
      awardStars(1, `Dừng ${sess.appName} đúng giờ thật ngoan!`, sess.appName);
    }
  }

  function getYouTubeManagedApp() {
    let yt = state.managedApps.find((a) => a.name.toLowerCase().includes('youtube kids'))
      || state.managedApps.find((a) => a.name.toLowerCase().includes('youtube'));
    if (!yt) {
      yt = {
        id: uid(),
        name: 'YouTube Kids',
        icon: '📺',
        color: '#EF4444',
        dailyLimitMinutes: 45,
        sessionLimitMinutes: 15,
        isEnabled: true,
        isManuallyLocked: false,
        extraGrantedTodayMinutes: 0,
        extraGrantedDateKey: '',
        customGentleMessage: ''
      };
      state.managedApps.unshift(yt);
      saveState();
    }
    return yt;
  }

  function stopTheaterIframe() {
    const iframe = document.getElementById('cu-nho-yt-iframe');
    if (iframe && iframe.contentWindow) {
      try {
        iframe.contentWindow.postMessage(JSON.stringify({ event: 'command', func: 'pauseVideo', args: [] }), '*');
        iframe.contentWindow.postMessage(JSON.stringify({ event: 'command', func: 'stopVideo', args: [] }), '*');
      } catch { /* ignore cross-origin */ }
    }
  }

  function openTheaterVideo(video) {
    const ytApp = getYouTubeManagedApp();
    const outcome = startOrCheckSession(ytApp, false);
    if (outcome === 'blocked') {
      ui.resumeVideoAfterExtra = video;
      return;
    }
    ui.theaterVideo = video;
    ui.resumeVideoAfterExtra = null;
    ui.showKidTimer = false;
    renderOverlays();
  }

  function grantExtraTime(app, minutes, extendDailyCap) {
    const safeMin = Math.max(1, minutes);
    const nowMs = Date.now();
    const today = dateKey(new Date(nowMs));

    if (state.activeSession) {
      state.activeSession.requestedExtraTime = true;
      stopActiveSession(false, nowMs);
    }

    const idx = state.managedApps.findIndex((a) => a.id === app.id);
    if (idx === -1) return;
    state.managedApps[idx].isManuallyLocked = false;
    const target = state.managedApps[idx];

    const dailyLeft = remainingDailySeconds(target, nowMs);
    const reqSec = safeMin * 60;
    let grantSec = reqSec;

    if (extendDailyCap) {
      const deficitSec = Math.max(0, reqSec - dailyLeft);
      const extraMin = Math.ceil(deficitSec / 60);
      if (extraMin > 0) {
        if (target.extraGrantedDateKey !== today) {
          target.extraGrantedDateKey = today;
          target.extraGrantedTodayMinutes = extraMin;
        } else {
          target.extraGrantedTodayMinutes += extraMin;
        }
        const globalLeft = remainingGlobalDailySeconds(nowMs);
        if (globalLeft !== null) {
          const gDeficitMin = Math.ceil(Math.max(0, reqSec - globalLeft) / 60);
          if (gDeficitMin > 0) state.settings.globalDailyCapMinutes += gDeficitMin;
        }
      }
    } else {
      grantSec = Math.min(reqSec, dailyLeft);
    }

    if (grantSec <= 0) {
      ui.shield = { app: target, reason: 'dailyLimitReached' };
      saveState();
      render();
      return;
    }

    state.activeSession = {
      id: uid(),
      appID: target.id,
      appName: target.name,
      icon: target.icon,
      color: target.color,
      startedAtMs: nowMs,
      plannedEndAtMs: nowMs + grantSec * 1000,
      allocatedSeconds: grantSec,
      dateKey: today,
      fiveMinWarned: grantSec <= 300,
      oneMinWarned: grantSec <= 60,
      requestedExtraTime: true
    };
    ui.shield = null;
    ui.modal = null;
    if (ui.resumeVideoAfterExtra && target.name.toLowerCase().includes('youtube')) {
      ui.theaterVideo = ui.resumeVideoAfterExtra;
      ui.resumeVideoAfterExtra = null;
    }
    saveState();
    showToast('⏱️', `Bố mẹ đã duyệt thêm ${formatMinutesText(grantSec)} cho ${target.name}.`);
    render();
  }

  function reconcileActiveSession() {
    const sess = state.activeSession;
    if (!sess) return false;
    const nowMs = Date.now();
    const rem = activeRemainingSeconds(sess, nowMs);
    const child = state.settings.childName || 'Bé yêu';
    let changed = false;

    if (state.settings.enableFiveMinuteWarning && !sess.fiveMinWarned && rem <= 300 && rem > 60) {
      sess.fiveMinWarned = true;
      const msg = `${child} ơi, còn 5 phút nữa cho ${sess.appName} thôi nhé. Mình chuẩn bị xem nốt đoạn này nào!`;
      showToast('🌙', msg, 6000);
      sendWebNotification('Cú Nhỏ nhắc nhẹ 🌙', msg);
      if (state.settings.enableGentleSound) playChime(state.settings.selectedChime);
      saveState();
      changed = true;
    }

    if (state.settings.enableOneMinuteWarning && !sess.oneMinWarned && rem <= 60 && rem > 0) {
      sess.oneMinWarned = true;
      const msg = `Còn 1 phút cuối cùng! Chuẩn bị tắt ${sess.appName} để nhận 1 ⭐ lấp lánh nhé ${child}!`;
      showToast('⭐', msg, 6000);
      sendWebNotification('Còn 1 phút cuối cùng ⭐', msg);
      if (state.settings.enableGentleSound) playChime('gentle_kalimba');
      saveState();
      changed = true;
    }

    if (rem <= 0 && !ui.shield) {
      const app = state.managedApps.find((a) => a.id === sess.appID) || {
        id: sess.appID, name: sess.appName, icon: sess.icon, color: sess.color,
        dailyLimitMinutes: 30, sessionLimitMinutes: 15, customGentleMessage: ''
      };
      // Tắt ngay video đang phát trong Góc Xem để dừng âm thanh lập tức trên iPad
      if (ui.theaterVideo) {
        stopTheaterIframe();
        ui.resumeVideoAfterExtra = ui.theaterVideo;
        ui.theaterVideo = null;
      }
      const isDailyUp = remainingDailySeconds(app, nowMs) <= 0;
      ui.shield = { app, reason: isDailyUp ? 'dailyLimitReached' : 'sessionEnded' };
      ui.showKidTimer = false;
      const msg = `Đã hết giờ dùng ${sess.appName} rồi. ${child} nghỉ mắt và bấm nhận ⭐ nhé!`;
      sendWebNotification(state.settings.shieldTitle, msg);
      if (state.settings.enableGentleSound) playChime('gentle_lullaby');
      changed = true;
    }
    return changed;
  }

  // ---------- Deep Link Handling (for iPad Shortcuts Automation) ----------
  function handleDeepLinks() {
    const params = new URLSearchParams(window.location.search);
    const action = (params.get('action') || '').toLowerCase();
    const appQuery = (params.get('app') || '').trim().toLowerCase();
    if (!action) return;

    const matchApp = () => {
      if (!appQuery) return state.managedApps[0];
      return state.managedApps.find((a) => a.name.toLowerCase() === appQuery)
        || state.managedApps.find((a) => a.name.toLowerCase().includes(appQuery) || appQuery.includes(a.name.toLowerCase()))
        || state.managedApps[0];
    };

    if (state.settings.hasCompletedOnboarding) {
      if (action === 'check' || action === 'start') {
        const app = matchApp();
        if (app) startOrCheckSession(app, true);
      } else if (action === 'shield') {
        const app = matchApp();
        if (app) {
          ui.shield = { app, reason: blockReason(app) || 'sessionEnded' };
        }
      } else if (action === 'stop') {
        if (state.activeSession) {
          const nearEnd = activeRemainingSeconds(state.activeSession) <= 90;
          stopActiveSession(nearEnd);
        }
      } else if (action === 'log') {
        const app = matchApp();
        const mins = Math.max(1, Number(params.get('minutes')) || (app ? clampedSessionLimitMinutes(app) : 15));
        if (app) {
          const nowMs = Date.now();
          state.sessionLogs.unshift({
            id: uid(),
            appID: app.id,
            appName: app.name,
            startedAtMs: nowMs - mins * 60 * 1000,
            endedAtMs: nowMs,
            durationSeconds: mins * 60,
            dateKey: dateKey(new Date(nowMs)),
            stoppedOnTime: true,
            earnedStar: state.settings.autoAwardStarOnTime
          });
          if (state.settings.autoAwardStarOnTime) {
            awardStars(1, `Hoàn thành phiên ${app.name} đúng giờ!`, app.name);
          }
          saveState();
          ui.shield = { app, reason: blockReason(app, nowMs) || 'sessionEnded' };
        }
      }
    }

    try {
      const cleanUrl = window.location.origin + window.location.pathname;
      window.history.replaceState({}, document.title, cleanUrl);
    } catch { /* ignore */ }
  }

  // ---------- Parent PIN Protection Helper ----------
  function requireParentAuth(title, subtitle, onSuccess) {
    if (state.settings.deviceMode === 'childOwnDevice' || state.settings.requireAuthForSettings) {
      ui.modal = { type: 'pin', title, subtitle, pin: '', error: '', onSuccess };
      renderModals();
    } else {
      onSuccess();
    }
  }

  // ---------- Animated Vector Owl Mascot ----------
  function owlSvg(mood = 'happy', size = 136) {
    const eyeMarkup = mood === 'sleepy'
      ? `<path d="M 55 76 Q 63 85 71 76" stroke="#4A3528" stroke-width="4" stroke-linecap="round" fill="none"/>
         <path d="M 89 76 Q 97 85 105 76" stroke="#4A3528" stroke-width="4" stroke-linecap="round" fill="none"/>`
      : mood === 'celebrating'
        ? `<path d="M 55 81 Q 63 70 71 81" stroke="#4A3528" stroke-width="4" stroke-linecap="round" fill="none"/>
           <path d="M 89 81 Q 97 70 105 81" stroke="#4A3528" stroke-width="4" stroke-linecap="round" fill="none"/>`
        : `<circle cx="63" cy="77" r="9.5" fill="#3E2B20"/>
           <circle cx="66" cy="74" r="3.2" fill="#FFFFFF"/>
           <circle cx="97" cy="77" r="9.5" fill="#3E2B20"/>
           <circle cx="100" cy="74" r="3.2" fill="#FFFFFF"/>
           ${mood === 'gentleWarning' ? '<rect x="52" y="66" width="22" height="6" rx="3" fill="#FBF1E6"/><rect x="86" y="66" width="22" height="6" rx="3" fill="#FBF1E6"/>' : ''}`;

    const wingRot = mood === 'celebrating' ? 32 : 12;
    const accentBadge = mood === 'sleepy'
      ? `<path d="M 134 112 A 12 12 0 1 1 122 100 A 9 9 0 1 0 134 112 Z" fill="#FBBF24"/>`
      : `<text x="128" y="120" font-size="20">⭐</text>`;

    return `
      <span class="owl-float" aria-hidden="true">
        <svg width="${size}" height="${size}" viewBox="0 0 160 160" fill="none" xmlns="http://www.w3.org/2000/svg">
          <defs>
            <radialGradient id="owlGlow" cx="50%" cy="50%" r="50%">
              <stop offset="0%" stop-color="#FFF8DC" stop-opacity="0.85"/>
              <stop offset="100%" stop-color="#FFF8DC" stop-opacity="0"/>
            </radialGradient>
            <linearGradient id="owlBody" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stop-color="#D9B79D"/>
              <stop offset="100%" stop-color="#BE9578"/>
            </linearGradient>
          </defs>
          <circle cx="80" cy="80" r="76" fill="url(#owlGlow)"/>
          <!-- Sparkles -->
          <text x="16" y="42" font-size="16">✨</text>
          <text x="128" y="44" font-size="14">⭐</text>
          ${accentBadge}
          <!-- Ears -->
          <path d="M 48 48 Q 38 24 62 38 Z" fill="#C8A387"/>
          <path d="M 112 48 Q 122 24 98 38 Z" fill="#C8A387"/>
          <!-- Wings -->
          <rect x="22" y="66" width="24" height="52" rx="12" fill="#B68B6E" transform="rotate(${wingRot} 34 92)"/>
          <rect x="114" y="66" width="24" height="52" rx="12" fill="#B68B6E" transform="rotate(${-wingRot} 126 92)"/>
          <!-- Body -->
          <rect x="34" y="34" width="92" height="104" rx="46" fill="url(#owlBody)"/>
          <!-- Belly -->
          <ellipse cx="80" cy="108" rx="31" ry="26" fill="#FBF1E6"/>
          <!-- Face discs -->
          <circle cx="64" cy="76" r="21" fill="#FBF1E6"/>
          <circle cx="96" cy="76" r="21" fill="#FBF1E6"/>
          <!-- Cheeks -->
          <ellipse cx="49" cy="88" rx="8" ry="4.5" fill="#F9A8D4" fill-opacity="0.58"/>
          <ellipse cx="111" cy="88" rx="8" ry="4.5" fill="#F9A8D4" fill-opacity="0.58"/>
          <!-- Eyes -->
          ${eyeMarkup}
          <!-- Beak -->
          <path d="M 73 83 Q 80 79 87 83 Q 84 92 80 94 Q 76 92 73 83 Z" fill="#F59E0B"/>
          <!-- Feet -->
          <rect x="57" y="133" width="16" height="7" rx="3.5" fill="#E89B54"/>
          <rect x="87" y="133" width="16" height="7" rx="3.5" fill="#E89B54"/>
        </svg>
      </span>
    `;
  }

  // ---------- Install Banner Check ----------
  function shouldShowInstallBanner() {
    if (state.settings.dismissedInstallBanner) return false;
    const isStandalone = window.navigator.standalone === true
      || window.matchMedia('(display-mode: standalone)').matches;
    return !isStandalone;
  }

  // ---------- Main Render Functions ----------
  function render() {
    const appEl = document.getElementById('app');
    if (!state.settings.hasCompletedOnboarding) {
      appEl.innerHTML = renderOnboarding();
      renderModals();
      renderOverlays();
      return;
    }

    const modeBadge = state.settings.deviceMode === 'sharedWithParent'
      ? '👨‍👩‍👧 Dùng chung máy'
      : '📱 Máy riêng của bé';

    let contentHtml = '';
    if (ui.activeTab === 'theater') contentHtml = renderTheaterShelf();
    else if (ui.activeTab === 'dashboard') contentHtml = renderDashboard();
    else if (ui.activeTab === 'apps') contentHtml = renderManagedApps();
    else if (ui.activeTab === 'reports') contentHtml = renderReportsAndStars();
    else contentHtml = renderSettings();

    appEl.innerHTML = `
      <header class="topbar">
        <div class="topbar-inner">
          <div class="brand-group">
            <img class="brand-icon" src="assets/icon-192.png" alt="Cú Nhỏ" />
            <div>
              <h1 class="brand-title">Cú Nhỏ</h1>
            </div>
          </div>
          <div class="topbar-actions">
            <span class="pill pill-indigo">${modeBadge}</span>
            <span class="pill pill-gold" data-action="go-stars" style="cursor:pointer">⭐ ${state.starState.balance}</span>
            <button class="icon-btn" data-action="${ui.activeTab === 'theater' ? 'open-add-video' : 'open-add-app'}" title="${ui.activeTab === 'theater' ? 'Thêm video / playlist' : 'Thêm ứng dụng'}">+</button>
          </div>
        </div>
      </header>

      <main class="main-content">
        ${shouldShowInstallBanner() ? renderInstallBanner() : ''}
        ${contentHtml}
      </main>

      <nav class="bottom-nav" aria-label="Điều hướng chính">
        ${navButton('theater', '🎬', 'Góc Xem')}
        ${navButton('dashboard', '🏠', 'Tổng quan')}
        ${navButton('apps', '📱', 'Ứng dụng')}
        ${navButton('reports', '📊', 'Thống kê')}
        ${navButton('settings', '⚙️', 'Cài đặt')}
      </nav>
    `;

    renderModals();
    renderOverlays();
  }

  function navButton(tab, emoji, label) {
    const active = ui.activeTab === tab ? 'active' : '';
    return `
      <button class="nav-item ${active}" data-action="switch-tab" data-tab="${tab}">
        <span class="nav-emoji">${emoji}</span>
        <span>${label}</span>
      </button>
    `;
  }

  function renderInstallBanner() {
    return `
      <div class="install-banner" style="margin-bottom:16px">
        <span style="font-size:24px">📲</span>
        <div class="install-banner-text">
          <strong>Cài Cú Nhỏ ra Màn hình chính iPad / iPhone:</strong>
          Chạm nút <strong>Chia sẻ (⎋)</strong> trên thanh Safari → chọn <strong>Thêm vào MH chính (Add to Home Screen)</strong> để dùng toàn màn hình như ứng dụng thật, miễn phí mãi mãi!
        </div>
        <button class="install-banner-close" data-action="dismiss-install" aria-label="Đóng">✕</button>
      </div>
    `;
  }

  // ---------- Tab 0: Góc Xem YouTube An Toàn (Single-Screen, Zero Setup) ----------
  function renderTheaterShelf() {
    const nowMs = Date.now();
    const ytApp = getYouTubeManagedApp();
    const dailyLeftSec = remainingDailySeconds(ytApp, nowMs);
    const nextSec = nextSessionAllocationSeconds(ytApp, nowMs);
    const blocked = blockReason(ytApp, nowMs);
    const isRunningYT = state.activeSession && state.activeSession.appID === ytApp.id;
    const runningRem = isRunningYT ? activeRemainingSeconds(state.activeSession, nowMs) : nextSec;

    const videos = state.safeVideos.filter((v) =>
      ui.theaterCategory === 'Tất cả' || v.category === ui.theaterCategory
    );

    return `
      <div class="stack">
        <section class="card theater-hero">
          <div style="display:flex;align-items:center;justify-content:space-between;gap:14px;flex-wrap:wrap">
            <div style="display:flex;align-items:center;gap:12px">
              ${owlSvg(blocked ? 'sleepy' : 'happy', 66)}
              <div>
                <div style="font-size:12px;font-weight:800;color:var(--kid-text-soft);letter-spacing:0.03em">RẠP CÚ NHỎ • TỰ TÍNH GIỜ & TỰ KHÓA</div>
                <h2 style="margin:2px 0 4px;font-size:20px;font-weight:900;font-family:var(--font-rounded);color:var(--kid-text)">
                  Chào ${escapeHtml(state.settings.childName)}! Chọn video nào?
                </h2>
                <div style="font-size:13px;font-weight:700;color:${blocked ? '#be123c' : '#047857'}">
                  ${blocked
                    ? `🌙 ${reasonBadgeText(blocked)} — Hẹn bé ngày mai nhé!`
                    : `⏱️ Phiên này: ${formatMinutesText(runningRem)} • Hôm nay còn: ${formatMinutesText(dailyLeftSec)}`}
                </div>
              </div>
            </div>
            <button class="btn btn-primary btn-sm" data-action="open-add-video">+ Thêm video</button>
          </div>
        </section>

        <div class="category-strip">
          ${VIDEO_CATEGORIES.map((cat) => `
            <button class="cat-pill ${ui.theaterCategory === cat ? 'active' : ''}" data-action="filter-video-cat" data-cat="${escapeHtml(cat)}">${escapeHtml(cat)}</button>
          `).join('')}
        </div>

        ${videos.length === 0
          ? `<div class="card" style="text-align:center;padding:30px">
               <div style="font-size:34px;margin-bottom:8px">🎬</div>
               <div style="font-weight:700;margin-bottom:10px">Chưa có video nào trong mục "${escapeHtml(ui.theaterCategory)}"</div>
               <button class="btn btn-primary btn-sm" data-action="open-add-video">+ Dán link YouTube ngay</button>
             </div>`
          : `<div class="video-grid">
              ${videos.map((v) => {
                const thumb = videoThumbnailUrl(v);
                return `
                  <article class="video-card">
                    <div class="video-thumb-wrap" data-action="open-video" data-id="${v.id}">
                      ${thumb
                        ? `<img class="video-thumb" src="${thumb}" alt="${escapeHtml(v.title)}" loading="lazy" />`
                        : `<div style="width:100%;height:100%;display:flex;align-items:center;justify-content:center;font-size:44px">🎬</div>`}
                      <span class="video-cat-tag">${escapeHtml(v.category || 'Hoạt hình')}</span>
                      <div class="video-play-badge">
                        <span class="video-play-circle">▶</span>
                      </div>
                    </div>
                    <div class="video-card-body">
                      <h3 class="video-title" data-action="open-video" data-id="${v.id}">${escapeHtml(v.title)}</h3>
                      <button class="lock-circle-btn" style="width:30px;height:30px;font-size:13px;flex-shrink:0" data-action="delete-video" data-id="${v.id}" title="Xóa video (cần PIN)">🗑️</button>
                    </div>
                  </article>
                `;
              }).join('')}
            </div>`}

        <div class="card" style="display:flex;gap:12px;align-items:flex-start;background:#fffbf0">
          <span style="font-size:24px">🔒</span>
          <div class="small-muted" style="line-height:1.5">
            <strong style="color:var(--text-primary)">Mẹo giữ bé ở riêng trong Cú Nhỏ trên iPad (không cần cài đặt gì):</strong><br/>
            Vào <em>Cài đặt iPad → Trợ năng → Truy cập được hướng dẫn (Guided Access)</em> bật lên 1 lần. Khi đưa iPad cho bé xem <strong>Góc Xem</strong>, chỉ cần <strong>bấm nút Nguồn (hoặc Home) 3 lần</strong> là bé không thể tự thoát sang ứng dụng khác!
          </div>
        </div>
      </div>
    `;
  }

  // ---------- Onboarding ----------
  function renderOnboarding() {
    const step = ui.onboardingStep;
    const d = ui.onboardingDraft;
    let body = '';

    if (step === 0) {
      body = `
        <div class="stack" style="align-items:center;text-align:center;margin-top:8px">
          ${owlSvg('happy', 142)}
          <h1 style="margin:0;font-size:26px;font-weight:800;font-family:var(--font-rounded);color:var(--kid-text)">Chào mừng đến với Cú Nhỏ</h1>
          <p class="muted" style="margin:0;max-width:360px">Giúp bé hình thành thói quen dùng iPad/iPhone lành mạnh qua lời nhắc dịu nhẹ, màn hình nghỉ mắt pastel và sao thưởng mỗi ngày.</p>
          <div class="card" style="width:100%;text-align:left;margin-top:6px">
            <label style="display:block;font-size:13.5px;font-weight:700;margin-bottom:8px">Tên gọi thân mật của bé</label>
            <input class="text-input" id="ob-child-name" type="text" placeholder="Ví dụ: Sóc, Bống, Minh Khôi..." value="${escapeHtml(d.childName)}" />
            <div class="small-muted" style="margin-top:8px">Cú Nhỏ sẽ gọi tên bé trong các lời nhắc nhẹ nhàng.</div>
          </div>
        </div>
      `;
    } else if (step === 1) {
      body = `
        <div class="stack" style="margin-top:10px">
          <div style="text-align:center">
            <h2 style="margin:0 0 6px;font-size:23px;font-weight:800">Chọn chế độ thiết bị</h2>
            <p class="muted" style="margin:0">Bạn có thể chuyển đổi linh hoạt bất cứ lúc nào trong Cài đặt.</p>
          </div>
          <button class="mode-option ${d.deviceMode === 'sharedWithParent' ? 'selected' : ''}" data-action="ob-mode" data-mode="sharedWithParent">
            <span style="font-size:28px">👨‍👩‍👧</span>
            <div style="flex:1">
              <div style="font-weight:700;font-size:15.5px;margin-bottom:4px">Dùng chung máy với bố mẹ</div>
              <div class="small-muted">Bố mẹ bật nhanh phiên cho bé trước khi đưa iPad/iPhone. Mọi cài đặt & duyệt thêm giờ khóa bằng mã PIN.</div>
            </div>
            <span style="font-size:18px">${d.deviceMode === 'sharedWithParent' ? '✅' : '⚪'}</span>
          </button>
          <button class="mode-option ${d.deviceMode === 'childOwnDevice' ? 'selected' : ''}" data-action="ob-mode" data-mode="childOwnDevice">
            <span style="font-size:28px">📱</span>
            <div style="flex:1">
              <div style="font-weight:700;font-size:15.5px;margin-bottom:4px">Máy riêng của bé</div>
              <div class="small-muted">Kết hợp link Phím tắt iPad/iPhone để tự kiểm soát khi bé mở ứng dụng. Luôn khóa mọi thao tác sửa bằng mã PIN.</div>
            </div>
            <span style="font-size:18px">${d.deviceMode === 'childOwnDevice' ? '✅' : '⚪'}</span>
          </button>
        </div>
      `;
    } else {
      body = `
        <div class="stack" style="margin-top:10px">
          <div style="text-align:center">
            <div style="font-size:42px;margin-bottom:4px">🔐</div>
            <h2 style="margin:0 0 6px;font-size:23px;font-weight:800">Tạo mã PIN Phụ huynh</h2>
            <p class="muted" style="margin:0">Dùng 4 chữ số để bảo vệ cài đặt và duyệt khi bé xin thêm giờ (để trống = mặc định <strong>1234</strong>).</p>
          </div>
          <div class="card stack" style="gap:12px">
            <div>
              <label class="small-muted" style="display:block;font-weight:700;margin-bottom:6px">Mã PIN 4 số</label>
              <input class="text-input" id="ob-pin" type="password" inputmode="numeric" maxlength="4" placeholder="Nhập 4 chữ số (mặc định: 1234)" value="${escapeHtml(d.pin)}" />
            </div>
            <div>
              <label class="small-muted" style="display:block;font-weight:700;margin-bottom:6px">Nhập lại mã PIN</label>
              <input class="text-input" id="ob-pin-confirm" type="password" inputmode="numeric" maxlength="4" placeholder="Xác nhận 4 chữ số" value="${escapeHtml(d.confirmPin)}" />
            </div>
            ${d.error ? `<div style="color:var(--coral);font-size:13px;font-weight:700">${escapeHtml(d.error)}</div>` : ''}
          </div>
          <div class="card" style="display:flex;gap:12px;align-items:center;background:#fffbf0">
            <span style="font-size:24px">🔔</span>
            <div class="small-muted">Khi bắt đầu, Cú Nhỏ sẽ kích hoạt âm thanh chuông êm dịu và xin quyền thông báo nếu trình duyệt hỗ trợ.</div>
          </div>
        </div>
      `;
    }

    return `
      <div class="onboarding-wrap">
        <div class="onboarding-inner">
          <div class="step-bars">
            <div class="step-bar ${step >= 0 ? 'done' : ''}"></div>
            <div class="step-bar ${step >= 1 ? 'done' : ''}"></div>
            <div class="step-bar ${step >= 2 ? 'done' : ''}"></div>
          </div>
          <div>${body}</div>
          <div class="btn-row" style="margin-top:8px">
            ${step > 0 ? `<button class="btn btn-neutral" style="flex:0 0 110px" data-action="ob-back">Quay lại</button>` : ''}
            <button class="btn btn-primary" data-action="ob-next">${step === 2 ? 'Bắt đầu dùng Cú Nhỏ' : 'Tiếp tục'}</button>
          </div>
        </div>
      </div>
    `;
  }

  // ---------- Tab 1: Dashboard ----------
  function renderDashboard() {
    const nowMs = Date.now();
    const today = dateKey(new Date(nowMs));
    const totalUsedSec = totalUsedSecondsToday(nowMs);
    const capEnabled = state.settings.globalDailyCapEnabled;
    const capSec = state.settings.globalDailyCapMinutes * 60;
    const pct = capEnabled && capSec > 0 ? Math.min(100, Math.round((totalUsedSec / capSec) * 100)) : 0;
    const sessionsToday = state.sessionLogs.filter((l) => l.dateKey === today).length + (state.activeSession ? 1 : 0);

    let activeCardHtml = '';
    if (state.activeSession) {
      const sess = state.activeSession;
      const rem = activeRemainingSeconds(sess, nowMs);
      const prog = Math.min(1, Math.max(0, (sess.allocatedSeconds - rem) / Math.max(1, sess.allocatedSeconds)));
      const phaseColor = rem <= 60 ? '#F43F5E' : (rem <= 300 ? '#F59E0B' : '#10B981');
      const dashOffset = 176 * prog;
      const appObj = state.managedApps.find((a) => a.id === sess.appID);
      const dailyLeft = appObj ? remainingDailySeconds(appObj, nowMs) : rem;

      activeCardHtml = `
        <section class="card active-hero" style="border-color:${hexToRgba(phaseColor, 0.45)}">
          <div class="active-hero-top">
            <div class="ring-wrap">
              <svg width="66" height="66" viewBox="0 0 66 66">
                <circle cx="33" cy="33" r="28" stroke="${hexToRgba(phaseColor, 0.18)}" stroke-width="6" fill="none"/>
                <circle data-live="hero-ring" cx="33" cy="33" r="28" stroke="${phaseColor}" stroke-width="6" stroke-linecap="round"
                  stroke-dasharray="176" stroke-dashoffset="${dashOffset.toFixed(1)}" fill="none"/>
              </svg>
              <span class="ring-center-emoji">${sess.icon}</span>
            </div>
            <div style="flex:1;min-width:0">
              <div style="display:flex;align-items:center;gap:6px;margin-bottom:3px">
                <span class="live-dot" style="background:${phaseColor}"></span>
                <span style="font-size:11px;font-weight:800;color:${phaseColor};letter-spacing:0.04em">ĐANG TRONG PHIÊN</span>
              </div>
              <div style="font-size:17px;font-weight:800">${escapeHtml(sess.appName)}</div>
              <div class="small-muted" data-live="hero-daily-left">Hôm nay còn: ${formatMinutesText(dailyLeft)}</div>
            </div>
            <div style="text-align:right">
              <div class="countdown-big" data-live="hero-countdown" style="color:${phaseColor}">${formatDuration(rem)}</div>
              <div class="small-muted">còn lại phiên</div>
            </div>
          </div>
          <div class="btn-row">
            <button class="btn btn-soft" data-action="open-kid-timer">✨ Màn hình của bé</button>
            <button class="btn btn-neutral" data-action="stop-session">⏹ Dừng & Lưu</button>
          </div>
        </section>
      `;
    }

    const appsHtml = state.managedApps.length === 0
      ? `<div class="card" style="text-align:center;padding:28px">
           <div style="font-size:36px;margin-bottom:8px">📱</div>
           <div style="font-weight:700;margin-bottom:10px">Chưa có ứng dụng nào trong danh sách</div>
           <button class="btn btn-primary" data-action="open-add-app">+ Thêm ứng dụng đầu tiên</button>
         </div>`
      : `<div class="grid-2col">${state.managedApps.map((app) => renderDashboardAppCard(app, nowMs)).join('')}</div>`;

    const summaryRingOffset = 176 * (1 - (capEnabled ? pct / 100 : 0.25));
    const summaryStroke = pct >= 90 ? '#F43F5E' : '#5558E8';

    return `
      <div class="stack">
        ${activeCardHtml}

        <section class="card">
          <div class="summary-row">
            <div>
              <div class="muted" style="font-weight:700">Hôm nay của ${escapeHtml(state.settings.childName)}</div>
              <div class="big-metric" data-live="today-total">${formatMinutesText(totalUsedSec)}</div>
              <div class="small-muted">
                ${capEnabled
                  ? `Tổng hạn mức ngày: ${state.settings.globalDailyCapMinutes} phút • ${sessionsToday} phiên`
                  : `${sessionsToday} phiên hôm nay • Chuỗi ngoan ${state.starState.currentStreakDays} ngày`}
              </div>
            </div>
            <div class="ring-wrap" style="width:72px;height:72px">
              <svg width="72" height="72" viewBox="0 0 66 66">
                <circle cx="33" cy="33" r="28" stroke="rgba(85,88,232,0.14)" stroke-width="6.5" fill="none"/>
                <circle cx="33" cy="33" r="28" stroke="${summaryStroke}" stroke-width="6.5" stroke-linecap="round"
                  stroke-dasharray="176" stroke-dashoffset="${summaryRingOffset.toFixed(1)}" fill="none"/>
              </svg>
              <div style="text-align:center;z-index:1">
                <div style="font-size:14px;font-weight:800">${capEnabled ? pct + '%' : sessionsToday}</div>
                <div style="font-size:10px;color:var(--text-secondary)">${capEnabled ? 'ngày' : 'phiên'}</div>
              </div>
            </div>
          </div>
        </section>

        <div>
          <div class="card-title-row" style="padding:0 4px">
            <h2 class="card-title">Ứng dụng đang quản lý</h2>
            <span class="small-muted">${state.managedApps.length} ứng dụng</span>
          </div>
          ${appsHtml}
        </div>

        <button class="card" data-action="go-theater" style="display:flex;align-items:center;gap:14px;text-align:left;width:100%;background:linear-gradient(135deg,#f5f3ff,#fff1f2)">
          <div style="width:46px;height:46px;border-radius:14px;background:linear-gradient(135deg,#6366F1,#EC4899);display:flex;align-items:center;justify-content:center;font-size:22px;flex-shrink:0">🎬</div>
          <div style="flex:1">
            <div style="font-weight:800;font-size:15px;margin-bottom:2px">Mở Góc Xem YouTube An Toàn (0 cài đặt)</div>
            <div class="small-muted">Bé xem ngay 1 màn hình trong Cú Nhỏ — tự tính giờ, nhắc nhẹ 5p/1p và tự dừng video + khóa pastel khi hết giờ.</div>
          </div>
          <span style="color:var(--text-secondary);font-weight:700">›</span>
        </button>
      </div>
    `;
  }

  function renderDashboardAppCard(app, nowMs) {
    const today = dateKey(new Date(nowMs));
    const usedSec = usedSecondsToday(app.id, nowMs);
    const effDailyMin = effectiveDailyLimitMinutes(app, today);
    const ratio = effDailyMin > 0 ? Math.min(100, (usedSec / (effDailyMin * 60)) * 100) : 100;
    const nextSec = nextSessionAllocationSeconds(app, nowMs);
    const isRunning = state.activeSession && state.activeSession.appID === app.id;
    const blocked = blockReason(app, nowMs) !== null;
    const isYouTube = app.name.toLowerCase().includes('youtube');

    const actionLabel = isRunning ? 'Đang chạy' : (blocked ? 'Hết giờ' : (isYouTube ? '🎬 Xem ngay' : 'Bắt đầu'));
    const actionBg = isRunning ? '#10B981' : (blocked ? '#F43F5E' : '#5558E8');
    const actionAttr = (!isRunning && !blocked && isYouTube) ? 'data-action="go-theater"' : `data-action="start-app" data-id="${app.id}"`;

    return `
      <div class="card app-card">
        <div class="app-row-top">
          <div class="app-badge" style="background:${hexToRgba(app.color, 0.14)}">${app.icon}</div>
          <div class="app-info">
            <div class="app-name">
              <span>${escapeHtml(app.name)}</span>
              ${app.isManuallyLocked ? '<span title="Đang khóa">🔒</span>' : ''}
            </div>
            <div class="small-muted">Phiên ${clampedSessionLimitMinutes(app)}p • Ngày ${effDailyMin}p</div>
          </div>
          <div class="app-actions">
            <button class="lock-circle-btn" data-action="toggle-lock" data-id="${app.id}" title="Khóa / Mở khóa nhanh">
              ${app.isManuallyLocked ? '🔒' : '🔓'}
            </button>
            <button class="btn btn-sm" style="background:${actionBg};color:#fff" ${actionAttr}>
              ${actionLabel}
            </button>
          </div>
        </div>
        <div>
          <div class="progress-track">
            <div class="progress-fill" style="width:${Math.max(ratio > 0 ? 4 : 0, ratio).toFixed(1)}%;background:${ratio >= 100 ? '#F43F5E' : app.color}"></div>
          </div>
          <div style="display:flex;justify-content:space-between;gap:8px;margin-top:6px;font-size:11.5px">
            <span class="small-muted">Đã dùng: ${formatMinutesText(usedSec)} / ${effDailyMin}p</span>
            <span style="font-weight:700;color:${nextSec > 0 ? 'var(--accent)' : 'var(--coral)'}">
              ${nextSec > 0 ? `Phiên kế: tối đa ${formatMinutesText(nextSec)}` : 'Đã khóa nghỉ ngơi'}
            </span>
          </div>
        </div>
      </div>
    `;
  }

  // ---------- Tab 2: Managed Apps ----------
  function renderManagedApps() {
    const existingLower = new Set(state.managedApps.map((a) => a.name.toLowerCase()));
    const availablePresets = PRESET_APPS.filter((p) => !existingLower.has(p.name.toLowerCase()));

    return `
      <div class="stack">
        <div class="card" style="display:flex;gap:12px;align-items:center;background:linear-gradient(135deg,#ecfdf5,#ffffff)">
          <span style="font-size:28px">🛡️</span>
          <div>
            <div style="font-weight:800;font-size:14.5px;margin-bottom:2px">Quy tắc thông minh: Phiên ≤ Ngày</div>
            <div class="small-muted">Tổng thời lượng các phiên trong ngày tự động co lại theo phần còn dư để không bao giờ vượt quá hạn mức mỗi ngày.</div>
          </div>
        </div>

        <section class="card stack" style="gap:10px">
          <div class="card-title-row" style="margin-bottom:4px">
            <h2 class="card-title">Danh sách ứng dụng (${state.managedApps.length})</h2>
            <button class="btn btn-soft btn-sm" data-action="open-add-app">+ Thêm mới</button>
          </div>

          ${state.managedApps.length === 0
            ? `<div class="muted" style="padding:10px 0">Chưa có ứng dụng nào. Hãy thêm từ gợi ý bên dưới hoặc bấm "+ Thêm mới".</div>`
            : state.managedApps.map((app) => `
                <div class="setting-row">
                  <div style="display:flex;align-items:center;gap:12px;flex:1;min-width:0">
                    <div class="app-badge" style="width:42px;height:42px;font-size:20px;background:${hexToRgba(app.color, 0.14)}">${app.icon}</div>
                    <div style="min-width:0">
                      <div style="font-weight:700;font-size:15px">${escapeHtml(app.name)} ${!app.isEnabled ? '<span class="pill" style="background:var(--bg-subtle);color:var(--text-secondary);font-size:10px;padding:2px 7px">Tạm tắt</span>' : ''}</div>
                      <div class="small-muted">${budgetSummaryText(app.dailyLimitMinutes, app.sessionLimitMinutes)}</div>
                    </div>
                  </div>
                  <div style="display:flex;gap:6px">
                    <button class="btn btn-neutral btn-sm" data-action="copy-app-link" data-id="${app.id}" title="Chép link Phím tắt">🔗</button>
                    <button class="btn btn-soft btn-sm" data-action="edit-app" data-id="${app.id}">Sửa</button>
                  </div>
                </div>
              `).join('')}
        </section>

        <section class="card">
          <div class="card-title-row">
            <h2 class="card-title">Thêm nhanh ứng dụng phổ biến</h2>
          </div>
          ${availablePresets.length === 0
            ? `<div class="small-muted">Bạn đã thêm tất cả ứng dụng gợi ý.</div>`
            : `<div class="preset-strip">
                ${availablePresets.map((p) => `
                  <button class="preset-chip" data-action="add-preset" data-name="${escapeHtml(p.name)}">
                    <span>${p.icon}</span>
                    <span>${escapeHtml(p.name)}</span>
                    <span style="color:var(--accent)">+</span>
                  </button>
                `).join('')}
              </div>`}
        </section>
      </div>
    `;
  }

  // ---------- Tab 3: Reports & Stars ----------
  function renderReportsAndStars() {
    return `
      <div class="stack">
        <div class="segmented">
          <button class="seg-btn ${ui.reportSubTab === 'stats' ? 'active' : ''}" data-action="report-subtab" data-sub="stats">📊 Thống kê</button>
          <button class="seg-btn ${ui.reportSubTab === 'stars' ? 'active' : ''}" data-action="report-subtab" data-sub="stars">⭐ Sao thưởng</button>
        </div>
        ${ui.reportSubTab === 'stats' ? renderStatisticsPanel() : renderStarRewardsPanel()}
      </div>
    `;
  }

  function renderStatisticsPanel() {
    const nowMs = Date.now();
    const keys = last7DateKeys();
    const today = dateKey(new Date(nowMs));
    const points = keys.map((k) => {
      let sec = state.sessionLogs.filter((l) => l.dateKey === k).reduce((a, b) => a + b.durationSeconds, 0);
      if (k === today && state.activeSession && state.activeSession.dateKey === today) {
        sec += activeElapsedSeconds(state.activeSession, nowMs);
      }
      return { key: k, label: shortWeekdayVi(k), mins: sec / 60, isToday: k === today };
    });

    const todayMin = Math.round(totalUsedSecondsToday(nowMs) / 60);
    const weekTotal = Math.round(points.reduce((a, p) => a + p.mins, 0));
    const avgDay = Math.round(weekTotal / 7);

    const capMin = state.settings.globalDailyCapEnabled ? state.settings.globalDailyCapMinutes : 0;
    const maxY = Math.max(30, capMin, ...points.map((p) => p.mins));

    // SVG Bar Chart
    const svgW = 560, svgH = 190, padL = 34, padR = 14, padT = 22, padB = 28;
    const plotW = svgW - padL - padR, plotH = svgH - padT - padB;
    const slotW = plotW / points.length;
    const barW = Math.min(38, slotW * 0.56);

    const barsSvg = points.map((p, idx) => {
      const h = Math.max(p.mins > 0 ? 5 : 2, (p.mins / maxY) * plotH);
      const x = padL + idx * slotW + (slotW - barW) / 2;
      const y = padT + plotH - h;
      const fill = p.isToday ? '#5558E8' : 'rgba(85, 88, 232, 0.34)';
      return `
        <rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${barW.toFixed(1)}" height="${h.toFixed(1)}" rx="7" fill="${fill}"/>
        ${p.mins >= 1 ? `<text x="${(x + barW / 2).toFixed(1)}" y="${Math.max(12, y - 5).toFixed(1)}" text-anchor="middle" font-size="11" font-weight="700" fill="#646982">${Math.round(p.mins)}</text>` : ''}
        <text x="${(x + barW / 2).toFixed(1)}" y="${svgH - 8}" text-anchor="middle" font-size="11.5" font-weight="${p.isToday ? '800' : '600'}" fill="${p.isToday ? '#5558E8' : '#646982'}">${p.label}</text>
      `;
    }).join('');

    let capLineSvg = '';
    if (capMin > 0) {
      const cy = padT + plotH - (capMin / maxY) * plotH;
      capLineSvg = `
        <line x1="${padL}" y1="${cy.toFixed(1)}" x2="${svgW - padR}" y2="${cy.toFixed(1)}" stroke="#F43F5E" stroke-width="1.6" stroke-dasharray="5 4" opacity="0.8"/>
        <text x="${svgW - padR}" y="${Math.max(12, cy - 5).toFixed(1)}" text-anchor="end" font-size="10.5" font-weight="700" fill="#F43F5E">Mức ngày ${capMin}p</text>
      `;
    }

    // Per-app breakdown
    const validSet = new Set(ui.weeklyBreakdown ? keys : [today]);
    const breakdown = state.managedApps.map((app) => {
      let sec = state.sessionLogs
        .filter((l) => l.appID === app.id && validSet.has(l.dateKey))
        .reduce((a, b) => a + b.durationSeconds, 0);
      if (state.activeSession && state.activeSession.appID === app.id && validSet.has(state.activeSession.dateKey)) {
        sec += activeElapsedSeconds(state.activeSession, nowMs);
      }
      return { app, mins: sec / 60 };
    }).sort((a, b) => b.mins - a.mins);

    const maxAppMin = Math.max(1, ...breakdown.map((b) => b.mins));

    return `
      <div class="kpi-grid">
        <div class="card kpi-card">
          <div style="font-size:18px">⏱️</div>
          <div class="kpi-value">${todayMin}p</div>
          <div class="small-muted">Hôm nay</div>
        </div>
        <div class="card kpi-card">
          <div style="font-size:18px">📅</div>
          <div class="kpi-value">${weekTotal}p</div>
          <div class="small-muted">7 ngày qua</div>
        </div>
        <div class="card kpi-card">
          <div style="font-size:18px">📈</div>
          <div class="kpi-value">${avgDay}p</div>
          <div class="small-muted">TB / ngày</div>
        </div>
      </div>

      <section class="card">
        <div class="card-title-row">
          <h3 class="card-title">Thời lượng 7 ngày gần nhất</h3>
          <span class="small-muted">Đơn vị: phút</span>
        </div>
        <div class="chart-container">
          <svg viewBox="0 0 ${svgW} ${svgH}" width="100%" style="display:block;overflow:visible">
            <line x1="${padL}" y1="${padT + plotH}" x2="${svgW - padR}" y2="${padT + plotH}" stroke="rgba(24,26,42,0.1)" stroke-width="1"/>
            <text x="${padL - 6}" y="${padT + 4}" text-anchor="end" font-size="10.5" fill="#646982">${Math.round(maxY)}</text>
            <text x="${padL - 6}" y="${padT + plotH / 2 + 4}" text-anchor="end" font-size="10.5" fill="#646982">${Math.round(maxY / 2)}</text>
            <text x="${padL - 6}" y="${padT + plotH + 4}" text-anchor="end" font-size="10.5" fill="#646982">0</text>
            ${capLineSvg}
            ${barsSvg}
          </svg>
        </div>
      </section>

      <section class="card stack" style="gap:12px">
        <div class="card-title-row" style="margin-bottom:0">
          <h3 class="card-title">Chi tiết theo ứng dụng</h3>
          <div class="segmented" style="width:170px">
            <button class="seg-btn ${!ui.weeklyBreakdown ? 'active' : ''}" style="padding:5px 8px;font-size:12px" data-action="breakdown-mode" data-weekly="false">Hôm nay</button>
            <button class="seg-btn ${ui.weeklyBreakdown ? 'active' : ''}" style="padding:5px 8px;font-size:12px" data-action="breakdown-mode" data-weekly="true">Tuần này</button>
          </div>
        </div>
        ${breakdown.every((b) => b.mins < 0.1)
          ? `<div class="muted" style="text-align:center;padding:14px 0">Chưa có dữ liệu sử dụng trong khoảng thời gian này.</div>`
          : breakdown.map((item) => `
              <div>
                <div style="display:flex;justify-content:space-between;margin-bottom:5px;font-size:14px">
                  <span style="font-weight:700">${item.app.icon} ${escapeHtml(item.app.name)}</span>
                  <span style="font-weight:800">${Math.round(item.mins)} phút</span>
                </div>
                <div class="progress-track">
                  <div class="progress-fill" style="width:${Math.max(item.mins > 0 ? 5 : 0, (item.mins / maxAppMin) * 100).toFixed(1)}%;background:${item.app.color}"></div>
                </div>
              </div>
            `).join('')}
      </section>
    `;
  }

  function renderStarRewardsPanel() {
    const s = state.starState;
    return `
      <section class="card star-jar-card stack" style="gap:14px">
        <div class="star-jar-top">
          ${owlSvg('celebrating', 88)}
          <div>
            <div style="font-size:13.5px;font-weight:700;color:var(--kid-text-soft)">Hũ sao của ${escapeHtml(state.settings.childName)}</div>
            <div style="display:flex;align-items:baseline;gap:8px;margin:4px 0">
              <span class="star-count-big">${s.balance}</span>
              <span style="font-size:26px">⭐</span>
            </div>
            <div style="font-size:12.5px;font-weight:700;color:#b45309">
              🔥 Chuỗi ${s.currentStreakDays} ngày • Tổng tích lũy ${s.lifetimeEarned} ⭐
            </div>
          </div>
        </div>
        <button class="btn btn-full" style="background:rgba(255,255,255,0.85);color:var(--kid-text)" data-action="bonus-star">
          ⭐ Tặng thêm +1 ⭐ khen bé ngoan
        </button>
      </section>

      <section class="card stack" style="gap:10px">
        <div class="card-title-row" style="margin-bottom:2px">
          <h3 class="card-title">Đổi sao lấy quà gia đình</h3>
          <button class="btn btn-soft btn-sm" data-action="open-add-reward">+ Thêm quà</button>
        </div>
        ${s.rewards.map((r) => {
          const canAfford = s.balance >= r.starCost;
          return `
            <div class="setting-row">
              <div style="display:flex;align-items:center;gap:12px">
                <div class="app-badge" style="width:42px;height:42px;font-size:20px;background:var(--gold-soft)">${r.icon}</div>
                <div>
                  <div style="font-weight:700;font-size:14.5px">${escapeHtml(r.title)}</div>
                  <div class="small-muted">${r.starCost} ⭐ ${r.timesRedeemed > 0 ? `• Đã đổi ${r.timesRedeemed} lần` : ''}</div>
                </div>
              </div>
              <button class="btn btn-sm ${canAfford ? 'btn-mint' : 'btn-neutral'}" ${canAfford ? '' : 'disabled'} data-action="redeem-reward" data-id="${r.id}">Đổi</button>
            </div>
          `;
        }).join('')}
      </section>

      ${s.transactions.length > 0 ? `
        <section class="card stack" style="gap:8px">
          <h3 class="card-title" style="margin-bottom:4px">Nhật ký sao gần đây</h3>
          ${s.transactions.slice(0, 8).map((tx) => `
            <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;font-size:13px">
              <span style="font-weight:800;width:54px;color:${tx.delta > 0 ? '#d97706' : 'var(--accent)'}">${tx.delta > 0 ? '+' : ''}${tx.delta} ⭐</span>
              <span style="flex:1">${escapeHtml(tx.reason)}</span>
              <span class="small-muted">${new Date(tx.dateMs).toLocaleTimeString('vi-VN', { hour: '2-digit', minute: '2-digit' })}</span>
            </div>
          `).join('')}
        </section>
      ` : ''}
    `;
  }

  // ---------- Tab 4: Settings ----------
  function renderSettings() {
    const needsUnlock = (state.settings.requireAuthForSettings || state.settings.deviceMode === 'childOwnDevice')
      && !ui.settingsUnlocked;

    if (needsUnlock) {
      return `
        <div class="card" style="text-align:center;padding:44px 24px">
          <div style="font-size:52px;margin-bottom:10px">🔐</div>
          <h2 style="margin:0 0 8px;font-size:21px;font-weight:800">Góc cài đặt Phụ huynh</h2>
          <p class="muted" style="max-width:340px;margin:0 auto 22px">Nhập mã PIN phụ huynh 4 số để điều chỉnh hạn mức, âm thanh và bảo mật.</p>
          <button class="btn btn-primary" data-action="unlock-settings">Mở khóa bằng mã PIN</button>
        </div>
      `;
    }

    const st = state.settings;
    const notifPerm = ('Notification' in window) ? Notification.permission : 'unsupported';

    return `
      <div class="stack">
        <section class="card">
          <h3 class="card-title" style="margin-bottom:12px">Hồ sơ & Chế độ thiết bị</h3>
          <div class="setting-row">
            <span style="font-weight:600">Tên của bé</span>
            <input class="text-input" style="max-width:190px;text-align:right" data-setting="childName" value="${escapeHtml(st.childName)}" />
          </div>
          <div class="setting-row">
            <span style="font-weight:600">Chế độ quản lý</span>
            <select class="select-input" style="max-width:245px" data-setting="deviceMode">
              <option value="sharedWithParent" ${st.deviceMode === 'sharedWithParent' ? 'selected' : ''}>Dùng chung máy với bố mẹ</option>
              <option value="childOwnDevice" ${st.deviceMode === 'childOwnDevice' ? 'selected' : ''}>Máy riêng của bé</option>
            </select>
          </div>
        </section>

        <section class="card">
          <h3 class="card-title" style="margin-bottom:8px">Hạn mức tổng toàn máy</h3>
          <div class="setting-row">
            <div>
              <div style="font-weight:600">Giới hạn tổng thời gian mỗi ngày</div>
              <div class="small-muted">Tổng mọi phiên & ứng dụng không vượt mức này</div>
            </div>
            <label class="ios-switch">
              <input type="checkbox" data-setting-bool="globalDailyCapEnabled" ${st.globalDailyCapEnabled ? 'checked' : ''} />
              <span class="ios-slider"></span>
            </label>
          </div>
          ${st.globalDailyCapEnabled ? `
            <div style="padding-top:10px">
              <div style="display:flex;justify-content:space-between;margin-bottom:6px;font-size:14px">
                <span>Tổng tối đa mỗi ngày</span>
                <strong style="color:var(--accent)" id="global-cap-label">${st.globalDailyCapMinutes} phút</strong>
              </div>
              <input class="range-input" type="range" min="15" max="240" step="15" value="${st.globalDailyCapMinutes}" data-setting-num="globalDailyCapMinutes" />
            </div>
          ` : ''}
        </section>

        <section class="card">
          <h3 class="card-title" style="margin-bottom:8px">Nhắc nhở dịu nhẹ & Âm thanh</h3>
          <div class="setting-row">
            <span style="font-weight:600">Nhắc nhẹ trước 5 phút</span>
            <label class="ios-switch">
              <input type="checkbox" data-setting-bool="enableFiveMinuteWarning" ${st.enableFiveMinuteWarning ? 'checked' : ''} />
              <span class="ios-slider"></span>
            </label>
          </div>
          <div class="setting-row">
            <span style="font-weight:600">Nhắc ấm áp trước 1 phút</span>
            <label class="ios-switch">
              <input type="checkbox" data-setting-bool="enableOneMinuteWarning" ${st.enableOneMinuteWarning ? 'checked' : ''} />
              <span class="ios-slider"></span>
            </label>
          </div>
          <div class="setting-row">
            <span style="font-weight:600">Phát chuông êm dịu khi nhắc</span>
            <label class="ios-switch">
              <input type="checkbox" data-setting-bool="enableGentleSound" ${st.enableGentleSound ? 'checked' : ''} />
              <span class="ios-slider"></span>
            </label>
          </div>
          ${st.enableGentleSound ? CHIME_OPTIONS.map((opt) => `
            <div class="setting-row">
              <button style="display:flex;align-items:center;gap:10px;flex:1;text-align:left;font-size:14.5px;font-weight:${st.selectedChime === opt.id ? '800' : '600'}"
                data-action="select-chime" data-chime="${opt.id}">
                <span>${opt.icon}</span>
                <span>${opt.title}</span>
                ${st.selectedChime === opt.id ? '<span style="color:var(--accent)">✓</span>' : ''}
              </button>
              <button class="btn btn-soft btn-sm" data-action="preview-chime" data-chime="${opt.id}">🔊 Nghe thử</button>
            </div>
          `).join('') : ''}
          ${notifPerm !== 'granted' && notifPerm !== 'unsupported' ? `
            <div style="padding-top:12px">
              <button class="btn btn-soft btn-full" data-action="request-notif">🔔 Bật quyền Thông báo trên iPad / iPhone</button>
            </div>
          ` : ''}
        </section>

        <section class="card stack" style="gap:12px">
          <h3 class="card-title" style="margin:0">Màn hình khóa dịu nhẹ & Sao thưởng</h3>
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Tiêu đề màn hình khóa</label>
            <input class="text-input" data-setting="shieldTitle" value="${escapeHtml(st.shieldTitle)}" />
          </div>
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Lời nhắn động viên bé</label>
            <textarea class="textarea-input" rows="2" data-setting="shieldSubtitle">${escapeHtml(st.shieldSubtitle)}</textarea>
          </div>
          <div class="setting-row" style="padding:4px 0">
            <span style="font-weight:600">Tự tặng +1 ⭐ khi bé dừng đúng giờ</span>
            <label class="ios-switch">
              <input type="checkbox" data-setting-bool="autoAwardStarOnTime" ${st.autoAwardStarOnTime ? 'checked' : ''} />
              <span class="ios-slider"></span>
            </label>
          </div>
          <button class="btn btn-soft btn-full" data-action="preview-shield">🌙 Xem thử Màn hình Khóa Dịu Nhẹ</button>
        </section>

        <section class="card stack" style="gap:10px">
          <h3 class="card-title" style="margin:0">Phím tắt iPadOS & Bảo mật Phụ huynh</h3>
          <div class="setting-row">
            <span style="font-weight:600">Khóa Cài đặt & Sửa ứng dụng bằng PIN</span>
            <label class="ios-switch">
              <input type="checkbox" data-setting-bool="requireAuthForSettings" ${st.requireAuthForSettings ? 'checked' : ''} />
              <span class="ios-slider"></span>
            </label>
          </div>
          <button class="btn btn-soft btn-full" data-action="open-shortcuts-guide">🪄 Hướng dẫn gắn Tự động hóa Phím tắt iPad</button>
          <div class="btn-row" style="margin-top:2px">
            <button class="btn btn-neutral" data-action="open-change-pin">🔑 Đổi mã PIN</button>
            <button class="btn btn-neutral" data-action="lock-settings">🔒 Khóa lại ngay</button>
          </div>
        </section>
      </div>
    `;
  }

  // ---------- Full-Screen Kid Pastel Overlays ----------
  function renderOverlays() {
    const root = document.getElementById('overlay-root');
    if (ui.shield) {
      const { app, reason } = ui.shield;
      const child = state.settings.childName || 'Bé';
      const customMsg = (app.customGentleMessage || '').trim();
      const bodyMsg = customMsg || `${child} ơi, ${state.settings.shieldSubtitle}`;
      const remDailyMin = Math.floor(remainingDailySeconds(app) / 60);
      const canEarnStar = Boolean(state.activeSession && state.settings.autoAwardStarOnTime);
      let hint = '';
      if (reason === 'manuallyLocked') hint = `Bố mẹ đang bật giờ nghỉ ngơi cho ${app.name}.`;
      else if (reason === 'globalDailyCapReached') hint = 'Hôm nay con đã dùng đủ tổng thời gian rồi, hẹn ngày mai nhé!';
      else if (reason === 'dailyLimitReached') hint = `Hôm nay ${app.name} đã đủ giờ rồi, hẹn ngày mai gặp lại nhé!`;
      else hint = remDailyMin > 0
        ? `Mắt nghỉ xíu nhé! Hôm nay ${app.name} vẫn còn ${remDailyMin} phút.`
        : 'Hôm nay con đã xem đủ giờ rồi, giỏi lắm!';

      root.innerHTML = `
        <div class="kid-fullscreen kid-shield-bg" role="dialog" aria-modal="true">
          <div class="kid-content">
            <div class="kid-glass-pill">
              <span>${app.icon}</span>
              <span>${escapeHtml(app.name)}</span>
              <span style="opacity:0.45">•</span>
              <span style="color:var(--kid-text-soft)">${reasonBadgeText(reason)}</span>
            </div>

            ${owlSvg('sleepy', 156)}

            <div class="kid-glass-card">
              <h2 class="kid-title">${escapeHtml(state.settings.shieldTitle)}</h2>
              <p class="kid-subtitle">${escapeHtml(bodyMsg)}</p>
              <div class="kid-hint-box">🌙 ${escapeHtml(hint)}</div>
            </div>

            <div class="stack" style="width:100%;gap:10px;margin-top:6px">
              <button class="btn btn-mint btn-full" style="padding:17px;font-size:17px;border-radius:20px" data-action="child-accept-lock">
                ${canEarnStar ? '⭐ Con tắt ngay & Nhận ⭐' : '💛 Con hiểu rồi, nghỉ mắt thôi!'}
              </button>
              <button class="btn btn-full" style="background:rgba(255,255,255,0.62);color:var(--kid-text);border-radius:999px;padding:12px" data-action="request-extra-time">
                🔒 Xin bố mẹ thêm thời gian
              </button>
            </div>
          </div>
        </div>
      `;
      return;
    }

    if (ui.theaterVideo && state.activeSession) {
      const vid = ui.theaterVideo;
      const sess = state.activeSession;
      const rem = activeRemainingSeconds(sess);
      const phaseColor = rem <= 60 ? '#F43F5E' : (rem <= 300 ? '#F59E0B' : '#34D399');
      const child = state.settings.childName || 'Bé';
      const embedUrl = videoEmbedUrl(vid);

      let warningHtml = '';
      if (rem <= 60) {
        warningHtml = `
          <div class="theater-warning-bar" style="background:linear-gradient(135deg,#ffe4e6,#fecdd3);color:#881337">
            <span style="font-size:20px">⭐</span>
            <span>Còn dưới 1 phút cuối cùng! ${escapeHtml(child)} chuẩn bị tắt để nhận 1 ngôi sao lấp lánh nhé!</span>
          </div>
        `;
      } else if (rem <= 300) {
        warningHtml = `
          <div class="theater-warning-bar">
            <span style="font-size:20px">🌙</span>
            <span>Cú Nhỏ nhắc nhẹ: Còn dưới 5 phút nữa thôi nhé ${escapeHtml(child)}! Mình xem nốt đoạn này nào.</span>
          </div>
        `;
      }

      root.innerHTML = `
        <div class="theater-fullscreen" role="dialog" aria-modal="true">
          <div class="theater-topbar">
            <div style="display:flex;align-items:center;gap:10px;min-width:0;flex:1">
              <button class="btn btn-sm" style="background:rgba(255,255,255,0.16);color:#fff" data-action="close-theater">✕ Thoát</button>
              <span style="font-weight:700;font-size:14.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${escapeHtml(vid.title)}</span>
            </div>

            <div style="display:flex;align-items:center;gap:8px">
              <div class="theater-timer-pill" data-live="theater-pill" style="border-color:${phaseColor}">
                <span class="live-dot" data-live="theater-dot" style="background:${phaseColor}"></span>
                <span data-live="theater-countdown">${formatDuration(rem)}</span>
              </div>
              <button class="btn btn-mint btn-sm" data-action="theater-stop-reward">⭐ Dừng & Nhận sao</button>
            </div>
          </div>

          <div data-live="theater-warning-slot">${warningHtml}</div>

          <div class="theater-stage">
            <iframe
              id="cu-nho-yt-iframe"
              src="${embedUrl}"
              title="${escapeHtml(vid.title)}"
              allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
              allowfullscreen
              referrerpolicy="strict-origin-when-cross-origin">
            </iframe>
          </div>

          <div class="theater-next-wrap">
            <div style="font-size:13px;font-weight:700;color:rgba(255,255,255,0.75);margin-bottom:8px">🎬 Video an toàn bố mẹ đã chọn</div>
            <div class="theater-next-strip">
              ${state.safeVideos.map((item) => {
                const isPlaying = item.id === vid.id;
                const th = videoThumbnailUrl(item);
                return `
                  <button class="theater-next-card ${isPlaying ? 'playing' : ''}" data-action="open-video" data-id="${item.id}">
                    ${th ? `<img src="${th}" alt="${escapeHtml(item.title)}" />` : `<div style="aspect-ratio:16/9;display:flex;align-items:center;justify-content:center;font-size:28px;background:rgba(255,255,255,0.08)">🎬</div>`}
                    <div class="theater-next-title">${isPlaying ? '▶ ' : ''}${escapeHtml(item.title)}</div>
                  </button>
                `;
              }).join('')}
            </div>
          </div>
        </div>
      `;
      return;
    }

    if (ui.showKidTimer && state.activeSession) {
      const sess = state.activeSession;
      const rem = activeRemainingSeconds(sess);
      const prog = Math.min(1, Math.max(0, (sess.allocatedSeconds - rem) / Math.max(1, sess.allocatedSeconds)));
      const mood = rem <= 60 ? 'sleepy' : (rem <= 300 ? 'gentleWarning' : 'happy');
      const ringColor = rem <= 60 ? '#F43F5E' : (rem <= 300 ? '#F59E0B' : '#10B981');
      const circ = 2 * Math.PI * 96;
      const offset = circ * prog;
      const child = state.settings.childName || 'Bé';
      const encourage = rem <= 60
        ? `${child} chuẩn bị chào tạm biệt ${sess.appName} nhé! Tắt đúng giờ sẽ nhận 1 ⭐ lấp lánh đó.`
        : rem <= 300
          ? `Còn vài phút nữa thôi, ${child} xem nốt đoạn này thật vui rồi nghỉ mắt nhé!`
          : `Chúc ${child} xem thật ngoan! Cú Nhỏ sẽ rung chuông êm dịu khi sắp hết giờ.`;

      root.innerHTML = `
        <div class="kid-fullscreen kid-timer-bg" role="dialog" aria-modal="true">
          <div style="width:100%;max-width:460px;display:flex;justify-content:space-between;align-items:center">
            <div class="kid-glass-pill"><span>${sess.icon}</span><span>${escapeHtml(sess.appName)}</span></div>
            <button class="kid-glass-pill" style="padding:8px 13px" data-action="close-kid-timer">✕</button>
          </div>

          <div class="kid-content">
            ${owlSvg(mood, 130)}

            <div class="kid-big-ring">
              <svg width="224" height="224" viewBox="0 0 224 224">
                <circle cx="112" cy="112" r="96" stroke="rgba(255,255,255,0.8)" stroke-width="16" fill="none"/>
                <circle data-live="kid-ring" cx="112" cy="112" r="96" stroke="${ringColor}" stroke-width="16" stroke-linecap="round"
                  stroke-dasharray="${circ.toFixed(1)}" stroke-dashoffset="${offset.toFixed(1)}" fill="none"/>
              </svg>
              <div style="z-index:1">
                <div class="kid-countdown-text" data-live="kid-countdown">${formatDuration(rem)}</div>
                <div style="font-size:13.5px;font-weight:700;color:var(--kid-text-soft)">${rem <= 60 ? 'Sắp hết giờ rồi 🌙' : (rem <= 300 ? 'Còn dưới 5 phút' : 'Thời gian còn lại')}</div>
              </div>
            </div>

            <p class="kid-subtitle" style="max-width:340px;color:var(--kid-text)">${escapeHtml(encourage)}</p>

            <button class="btn btn-mint btn-full" style="padding:16px;font-size:16.5px;border-radius:18px" data-action="stop-session">
              ⭐ Con dừng sớm & Nghỉ mắt nhé!
            </button>
          </div>
        </div>
      `;
      return;
    }

    root.innerHTML = '';
  }

  // ---------- Modals ----------
  function renderModals() {
    const root = document.getElementById('modal-root');
    const m = ui.modal;
    if (!m) {
      root.innerHTML = '';
      return;
    }

    let inner = '';
    if (m.type === 'pin') {
      const dots = [0, 1, 2, 3].map((i) => `<span class="pin-dot ${i < m.pin.length ? 'filled' : ''}"></span>`).join('');
      const keys = [1, 2, 3, 4, 5, 6, 7, 8, 9, '', 0, '⌫'].map((k) => {
        if (k === '') return `<div></div>`;
        if (k === '⌫') return `<button class="pin-key" style="background:transparent" data-action="pin-back">⌫</button>`;
        return `<button class="pin-key" data-action="pin-digit" data-digit="${k}">${k}</button>`;
      }).join('');

      inner = `
        <div class="card-title-row">
          <h3 class="card-title">${escapeHtml(m.title)}</h3>
          <button class="muted" style="font-size:15px;font-weight:700" data-action="close-modal">Đóng</button>
        </div>
        <div style="text-align:center">
          <div style="font-size:38px">🔐</div>
          <p class="muted" style="margin:6px 0 4px">${escapeHtml(m.subtitle)}</p>
          <div class="pin-dots ${m.shake ? 'shake' : ''}">${dots}</div>
          <div style="min-height:20px;color:var(--coral);font-size:13px;font-weight:700">${escapeHtml(m.error || '')}</div>
          <div class="pin-pad">${keys}</div>
        </div>
      `;
    } else if (m.type === 'extraTime') {
      const app = m.app;
      const dailyLeftMin = Math.floor(remainingDailySeconds(app) / 60);
      inner = `
        <div class="card-title-row">
          <h3 class="card-title">Duyệt thêm thời gian</h3>
          <button class="muted" style="font-size:15px;font-weight:700" data-action="close-modal">Đóng</button>
        </div>
        <div class="stack" style="gap:14px">
          <div style="display:flex;align-items:center;gap:12px;padding:12px;border-radius:16px;background:var(--bg-canvas)">
            <div class="app-badge" style="background:${hexToRgba(app.color, 0.16)}">${app.icon}</div>
            <div>
              <div style="font-weight:800">${escapeHtml(app.name)}</div>
              <div class="small-muted">Hạn mức ngày còn lại: ${dailyLeftMin} phút</div>
            </div>
          </div>
          <div>
            <div style="font-size:13.5px;font-weight:700;margin-bottom:8px">Chọn thời gian cho bé thêm</div>
            <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:8px">
              ${[5, 10, 15, 20].map((min) => `
                <button class="btn ${m.minutes === min ? 'btn-primary' : 'btn-soft'}" style="padding:12px 6px" data-action="extra-pick-min" data-min="${min}">+${min}p</button>
              `).join('')}
            </div>
          </div>
          <div class="setting-row" style="padding:6px 0">
            <div>
              <div style="font-weight:700;font-size:14px">Cho phép vượt hạn mức ngày hôm nay</div>
              <div class="small-muted">${m.extendDaily ? `Cấp trọn ${m.minutes} phút ngay cả khi đã chạm trần ngày.` : `Chỉ cấp tối đa trong phần còn lại (${dailyLeftMin}p).`}</div>
            </div>
            <label class="ios-switch">
              <input type="checkbox" data-action="extra-toggle-cap" ${m.extendDaily ? 'checked' : ''} />
              <span class="ios-slider"></span>
            </label>
          </div>
          <button class="btn btn-primary btn-full" ${(!m.extendDaily && dailyLeftMin <= 0) ? 'disabled' : ''} data-action="confirm-extra-time">
            Đồng ý cho bé thêm ${m.minutes} phút
          </button>
        </div>
      `;
    } else if (m.type === 'appEditor') {
      const d = m.draft;
      inner = `
        <div class="card-title-row">
          <h3 class="card-title">${m.isNew ? 'Thêm ứng dụng mới' : 'Chỉnh sửa ứng dụng'}</h3>
          <button class="muted" style="font-size:15px;font-weight:700" data-action="close-modal">Hủy</button>
        </div>
        <div class="stack" style="gap:14px">
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Tên ứng dụng</label>
            <input class="text-input" id="ed-name" placeholder="VD: YouTube Kids, Roblox..." value="${escapeHtml(d.name)}" />
          </div>
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:6px">Biểu tượng</label>
            <div style="display:flex;flex-wrap:wrap;gap:8px">
              ${ICON_CHOICES.map((ic) => `
                <button style="width:40px;height:40px;border-radius:12px;font-size:20px;background:${d.icon === ic ? hexToRgba(d.color, 0.24) : 'var(--bg-subtle)'};border:2px solid ${d.icon === ic ? d.color : 'transparent'}"
                  data-action="ed-icon" data-icon="${ic}">${ic}</button>
              `).join('')}
            </div>
          </div>
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:6px">Màu đại diện</label>
            <div style="display:flex;gap:10px;flex-wrap:wrap">
              ${COLOR_CHOICES.map((c) => `
                <button style="width:28px;height:28px;border-radius:50%;background:${c};box-shadow:${d.color === c ? `0 0 0 3px #fff, 0 0 0 5px ${c}` : 'none'}"
                  data-action="ed-color" data-color="${c}"></button>
              `).join('')}
            </div>
          </div>
          <div style="padding:14px;border-radius:16px;background:var(--bg-canvas)" class="stack">
            <div>
              <div style="display:flex;justify-content:space-between;font-size:14px;margin-bottom:6px">
                <strong>☀️ Hạn mức mỗi ngày</strong>
                <strong style="color:var(--accent)" id="ed-daily-val">${d.dailyLimitMinutes} phút</strong>
              </div>
              <input class="range-input" id="ed-daily" type="range" min="5" max="180" step="5" value="${d.dailyLimitMinutes}" />
            </div>
            <div>
              <div style="display:flex;justify-content:space-between;font-size:14px;margin-bottom:6px">
                <strong>⏱️ Hạn mức mỗi phiên</strong>
                <strong style="color:var(--mint)" id="ed-session-val">${d.sessionLimitMinutes} phút</strong>
              </div>
              <input class="range-input" id="ed-session" type="range" min="5" max="${d.dailyLimitMinutes}" step="5" value="${d.sessionLimitMinutes}" style="accent-color:var(--mint)" />
            </div>
            <div class="small-muted" id="ed-summary" style="font-weight:700;color:var(--accent)">
              ℹ️ ${budgetSummaryText(d.dailyLimitMinutes, d.sessionLimitMinutes)}
            </div>
          </div>
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Lời nhắn dịu nhẹ riêng (tuỳ chọn)</label>
            <input class="text-input" id="ed-msg" placeholder="Để trống để dùng lời nhắn mặc định" value="${escapeHtml(d.customGentleMessage)}" />
          </div>
          <button class="btn btn-primary btn-full" data-action="save-app-editor">Lưu ứng dụng</button>
          ${!m.isNew ? `<button class="btn btn-danger-soft btn-full" data-action="delete-app-editor" data-id="${d.id}">🗑️ Xóa ứng dụng này</button>` : ''}
        </div>
      `;
    } else if (m.type === 'shortcuts') {
      const baseUrl = window.location.origin + window.location.pathname;
      const sampleApp = state.managedApps[0]?.name || 'YouTube Kids';
      const checkUrl = `${baseUrl}?action=check&app=${encodeURIComponent(sampleApp)}`;
      const stopUrl = `${baseUrl}?action=stop`;
      inner = `
        <div class="card-title-row">
          <h3 class="card-title">🪄 Tự động hóa Phím tắt iPad</h3>
          <button class="muted" style="font-size:15px;font-weight:700" data-action="close-modal">Xong</button>
        </div>
        <div class="stack" style="gap:14px">
          <div class="small-muted">
            Kết nối ứng dụng <strong>Phím tắt (Shortcuts)</strong> có sẵn trên iPad để mỗi khi bé mở ứng dụng trong danh sách, Cú Nhỏ tự tính giờ hoặc hiện màn hình khóa dịu nhẹ nếu đã hết hạn mức:
          </div>
          <div style="padding:14px;border-radius:16px;background:var(--bg-canvas)" class="stack">
            <div style="font-weight:800;font-size:14px;color:var(--accent)">1. Khi bé MỞ ứng dụng (VD: ${escapeHtml(sampleApp)})</div>
            <div class="small-muted">Mở app <strong>Phím tắt</strong> → tab <strong>Tự động hóa</strong> → <strong>+</strong> → <strong>Ứng dụng</strong> → chọn <strong>${escapeHtml(sampleApp)}</strong> → tick <strong>Được mở</strong> + <strong>Chạy ngay lập tức</strong> → thêm hành động <strong>Mở URL (Open URLs)</strong> với đường dẫn:</div>
            <div class="url-copy-box">${escapeHtml(checkUrl)}</div>
            <button class="btn btn-soft btn-sm" data-action="copy-text" data-text="${escapeHtml(checkUrl)}">📋 Sao chép link Kiểm tra giờ</button>
          </div>
          <div style="padding:14px;border-radius:16px;background:var(--bg-canvas)" class="stack">
            <div style="font-weight:800;font-size:14px;color:var(--mint)">2. Khi bé ĐÓNG ứng dụng (tự lưu & tặng ⭐)</div>
            <div class="small-muted">Tạo Tự động hóa thứ hai cho cùng ứng dụng → tick <strong>Được đóng</strong> + <strong>Chạy ngay lập tức</strong> → <strong>Mở URL</strong>:</div>
            <div class="url-copy-box">${escapeHtml(stopUrl)}</div>
            <button class="btn btn-soft btn-sm" data-action="copy-text" data-text="${escapeHtml(stopUrl)}">📋 Sao chép link Kết thúc phiên</button>
          </div>
          <div class="small-muted">
            💡 <strong>Mẹo trên iPad:</strong> Bạn có thể bấm nút 🔗 ở tab <strong>Ứng dụng</strong> để sao chép nhanh link riêng cho từng app, và kết hợp thêm <em>Cài đặt → Thời gian sử dụng → Giới hạn ứng dụng</em> có sẵn miễn phí của Apple để khóa cứng hệ thống.
          </div>
        </div>
      `;
    } else if (m.type === 'addReward') {
      inner = `
        <div class="card-title-row">
          <h3 class="card-title">Thêm phần quà gia đình</h3>
          <button class="muted" style="font-size:15px;font-weight:700" data-action="close-modal">Hủy</button>
        </div>
        <div class="stack" style="gap:12px">
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Tên phần quà</label>
            <input class="text-input" id="rw-title" placeholder="VD: Đi ăn kem cùng bố mẹ" />
          </div>
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Số sao cần đổi</label>
            <input class="text-input" id="rw-cost" type="number" min="1" max="100" value="5" />
          </div>
          <button class="btn btn-primary btn-full" data-action="confirm-add-reward">Thêm quà thưởng</button>
        </div>
      `;
    } else if (m.type === 'changePin') {
      inner = `
        <div class="card-title-row">
          <h3 class="card-title">Đổi mã PIN Phụ huynh</h3>
          <button class="muted" style="font-size:15px;font-weight:700" data-action="close-modal">Hủy</button>
        </div>
        <div class="stack" style="gap:12px">
          <input class="text-input" id="cp-pin1" type="password" inputmode="numeric" maxlength="4" placeholder="Mã PIN mới (4 số)" />
          <input class="text-input" id="cp-pin2" type="password" inputmode="numeric" maxlength="4" placeholder="Nhập lại mã PIN mới" />
          ${m.error ? `<div style="color:var(--coral);font-size:13px;font-weight:700">${escapeHtml(m.error)}</div>` : ''}
          <button class="btn btn-primary btn-full" data-action="confirm-change-pin">Lưu mã PIN mới</button>
        </div>
      `;
    } else if (m.type === 'addVideo') {
      inner = `
        <div class="card-title-row">
          <h3 class="card-title">🎬 Thêm video / playlist YouTube</h3>
          <button class="muted" style="font-size:15px;font-weight:700" data-action="close-modal">Hủy</button>
        </div>
        <div class="stack" style="gap:12px">
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Dán link YouTube hoặc YouTube Kids</label>
            <input class="text-input" id="vid-url" placeholder="https://www.youtube.com/watch?v=... hoặc link playlist" value="${escapeHtml(m.url || '')}" />
            <div class="small-muted" id="vid-url-hint" style="margin-top:5px">Hỗ trợ link video, Shorts, youtu.be và danh sách phát (playlist).</div>
          </div>
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Tên hiển thị cho bé</label>
            <input class="text-input" id="vid-title" placeholder="Tự động điền khi dán link hoặc tự nhập..." value="${escapeHtml(m.title || '')}" />
          </div>
          <div>
            <label class="small-muted" style="display:block;font-weight:700;margin-bottom:5px">Chủ đề</label>
            <select class="select-input" id="vid-cat">
              ${VIDEO_CATEGORIES.filter((c) => c !== 'Tất cả').map((c) => `
                <option value="${escapeHtml(c)}" ${(m.category || 'Hoạt hình') === c ? 'selected' : ''}>${escapeHtml(c)}</option>
              `).join('')}
            </select>
          </div>
          ${m.error ? `<div style="color:var(--coral);font-size:13px;font-weight:700">${escapeHtml(m.error)}</div>` : ''}
          <button class="btn btn-primary btn-full" data-action="confirm-add-video">Thêm vào Góc Xem của bé</button>
        </div>
      `;
    }

    root.innerHTML = `
      <div class="modal-backdrop" data-action="backdrop-close">
        <div class="modal-sheet">
          ${inner}
        </div>
      </div>
    `;
  }

  // ---------- Live 1-Second DOM Ticker (Zero Flicker) ----------
  function updateLiveTick() {
    if (!state.activeSession) return;
    if (reconcileActiveSession()) {
      // Nếu vừa chạm mốc 5p/1p mà đang mở Theater, chỉ cập nhật banner nhẹ mà KHÔNG tải lại iframe video!
      if (ui.theaterVideo && !ui.shield) {
        updateTheaterLiveElements();
      } else {
        render();
      }
      return;
    }

    const nowMs = Date.now();
    const sess = state.activeSession;
    const rem = activeRemainingSeconds(sess, nowMs);
    const prog = Math.min(1, Math.max(0, (sess.allocatedSeconds - rem) / Math.max(1, sess.allocatedSeconds)));
    const phaseColor = rem <= 60 ? '#F43F5E' : (rem <= 300 ? '#F59E0B' : '#10B981');

    const heroCd = document.querySelector('[data-live="hero-countdown"]');
    if (heroCd) {
      heroCd.textContent = formatDuration(rem);
      heroCd.style.color = phaseColor;
    }
    const heroRing = document.querySelector('[data-live="hero-ring"]');
    if (heroRing) {
      heroRing.setAttribute('stroke-dashoffset', (176 * prog).toFixed(1));
      heroRing.setAttribute('stroke', phaseColor);
    }
    const heroDaily = document.querySelector('[data-live="hero-daily-left"]');
    if (heroDaily) {
      const appObj = state.managedApps.find((a) => a.id === sess.appID);
      if (appObj) heroDaily.textContent = `Hôm nay còn: ${formatMinutesText(remainingDailySeconds(appObj, nowMs))}`;
    }
    const todayTotal = document.querySelector('[data-live="today-total"]');
    if (todayTotal) {
      todayTotal.textContent = formatMinutesText(totalUsedSecondsToday(nowMs));
    }

    const kidCd = document.querySelector('[data-live="kid-countdown"]');
    if (kidCd) {
      kidCd.textContent = formatDuration(rem);
    }
    const kidRing = document.querySelector('[data-live="kid-ring"]');
    if (kidRing) {
      const circ = 2 * Math.PI * 96;
      kidRing.setAttribute('stroke-dashoffset', (circ * prog).toFixed(1));
      kidRing.setAttribute('stroke', phaseColor);
    }

    if (ui.theaterVideo) {
      updateTheaterLiveElements();
    }
  }

  function updateTheaterLiveElements() {
    if (!state.activeSession || !ui.theaterVideo) return;
    const rem = activeRemainingSeconds(state.activeSession);
    const phaseColor = rem <= 60 ? '#F43F5E' : (rem <= 300 ? '#F59E0B' : '#34D399');
    const child = state.settings.childName || 'Bé';

    const tCd = document.querySelector('[data-live="theater-countdown"]');
    if (tCd) tCd.textContent = formatDuration(rem);
    const tPill = document.querySelector('[data-live="theater-pill"]');
    if (tPill) tPill.style.borderColor = phaseColor;
    const tDot = document.querySelector('[data-live="theater-dot"]');
    if (tDot) tDot.style.background = phaseColor;

    const slot = document.querySelector('[data-live="theater-warning-slot"]');
    if (slot) {
      const targetTier = rem <= 60 ? '1m' : (rem <= 300 ? '5m' : 'none');
      if (slot.dataset.tier !== targetTier) {
        slot.dataset.tier = targetTier;
        if (targetTier === '1m') {
          slot.innerHTML = `
            <div class="theater-warning-bar" style="background:linear-gradient(135deg,#ffe4e6,#fecdd3);color:#881337">
              <span style="font-size:20px">⭐</span>
              <span>Còn dưới 1 phút cuối cùng! ${escapeHtml(child)} chuẩn bị tắt để nhận 1 ngôi sao lấp lánh nhé!</span>
            </div>
          `;
        } else if (targetTier === '5m') {
          slot.innerHTML = `
            <div class="theater-warning-bar">
              <span style="font-size:20px">🌙</span>
              <span>Cú Nhỏ nhắc nhẹ: Còn dưới 5 phút nữa thôi nhé ${escapeHtml(child)}! Mình xem nốt đoạn này nào.</span>
            </div>
          `;
        } else {
          slot.innerHTML = '';
        }
      }
    }
  }

  // ---------- Global Event Delegation ----------
  document.addEventListener('click', (e) => {
    const target = e.target.closest('[data-action]');
    if (!target) return;
    const action = target.dataset.action;

    switch (action) {
      case 'switch-tab':
        ui.activeTab = target.dataset.tab;
        render();
        break;
      case 'go-stars':
        ui.activeTab = 'reports';
        ui.reportSubTab = 'stars';
        render();
        break;
      case 'dismiss-install':
        state.settings.dismissedInstallBanner = true;
        saveState();
        render();
        break;

      // Onboarding
      case 'ob-mode':
        ui.onboardingDraft.deviceMode = target.dataset.mode;
        render();
        break;
      case 'ob-back':
        ui.onboardingStep = Math.max(0, ui.onboardingStep - 1);
        render();
        break;
      case 'ob-next': {
        if (ui.onboardingStep === 0) {
          const inp = document.getElementById('ob-child-name');
          if (inp) ui.onboardingDraft.childName = inp.value;
          ui.onboardingStep = 1;
          render();
        } else if (ui.onboardingStep === 1) {
          ui.onboardingStep = 2;
          render();
        } else {
          const p1 = (document.getElementById('ob-pin')?.value || '').replace(/\D/g, '').slice(0, 4);
          const p2 = (document.getElementById('ob-pin-confirm')?.value || '').replace(/\D/g, '').slice(0, 4);
          ui.onboardingDraft.pin = p1;
          ui.onboardingDraft.confirmPin = p2;
          if (p1.length > 0 && p1.length < 4) {
            ui.onboardingDraft.error = 'Mã PIN cần đủ 4 chữ số.';
            render();
            return;
          }
          if (p1.length === 4 && p1 !== p2) {
            ui.onboardingDraft.error = 'Hai lần nhập mã PIN chưa khớp.';
            render();
            return;
          }
          const finalPin = p1.length === 4 ? p1 : '1234';
          state.settings.childName = ui.onboardingDraft.childName.trim() || 'Bé Yêu';
          state.settings.deviceMode = ui.onboardingDraft.deviceMode;
          state.settings.parentPinHash = simpleHashPin(finalPin);
          state.settings.hasCompletedOnboarding = true;
          saveState();
          unlockAudio();
          if ('Notification' in window && Notification.permission === 'default') {
            Notification.requestPermission().catch(() => {});
          }
          render();
          showToast('🦉', `Chào mừng ${state.settings.childName} đến với Cú Nhỏ!`);
        }
        break;
      }

      // Dashboard & Session
      case 'start-app': {
        const app = state.managedApps.find((a) => a.id === target.dataset.id);
        if (app) startOrCheckSession(app, true);
        break;
      }
      case 'toggle-lock': {
        const idx = state.managedApps.findIndex((a) => a.id === target.dataset.id);
        if (idx !== -1) {
          state.managedApps[idx].isManuallyLocked = !state.managedApps[idx].isManuallyLocked;
          if (state.managedApps[idx].isManuallyLocked && state.activeSession?.appID === state.managedApps[idx].id) {
            stopActiveSession(false);
          }
          saveState();
          render();
        }
        break;
      }
      case 'open-kid-timer':
        ui.showKidTimer = true;
        renderOverlays();
        break;
      case 'close-kid-timer':
        ui.showKidTimer = false;
        renderOverlays();
        break;
      case 'stop-session':
        stopActiveSession(true);
        render();
        break;

      // Kid Shield
      case 'child-accept-lock':
        if (state.settings.enableGentleSound) playChime('gentle_windchime');
        if (state.activeSession) stopActiveSession(true);
        ui.shield = null;
        render();
        break;
      case 'request-extra-time': {
        if (!ui.shield) return;
        const shieldApp = ui.shield.app;
        ui.modal = {
          type: 'pin',
          title: 'Bố mẹ xác nhận',
          subtitle: `Nhập mã PIN phụ huynh để duyệt thêm thời gian cho ${shieldApp.name}.`,
          pin: '',
          error: '',
          onSuccess: () => {
            ui.modal = { type: 'extraTime', app: shieldApp, minutes: 5, extendDaily: true };
            renderModals();
          }
        };
        renderModals();
        break;
      }
      case 'extra-pick-min':
        if (ui.modal && ui.modal.type === 'extraTime') {
          ui.modal.minutes = Number(target.dataset.min);
          renderModals();
        }
        break;
      case 'confirm-extra-time':
        if (ui.modal && ui.modal.type === 'extraTime') {
          grantExtraTime(ui.modal.app, ui.modal.minutes, ui.modal.extendDaily);
        }
        break;

      // Managed Apps CRUD
      case 'open-add-app':
        requireParentAuth('Mở khóa thêm ứng dụng', 'Xác nhận phụ huynh để thêm ứng dụng vào danh sách.', () => {
          ui.modal = {
            type: 'appEditor',
            isNew: true,
            draft: {
              id: uid(), name: '', icon: '📺', color: '#6366F1',
              dailyLimitMinutes: 45, sessionLimitMinutes: 15,
              isEnabled: true, isManuallyLocked: false,
              extraGrantedTodayMinutes: 0, extraGrantedDateKey: '', customGentleMessage: ''
            }
          };
          renderModals();
        });
        break;
      case 'edit-app': {
        const app = state.managedApps.find((a) => a.id === target.dataset.id);
        if (!app) return;
        requireParentAuth('Mở khóa chỉnh sửa', 'Xác nhận phụ huynh để điều chỉnh giới hạn ứng dụng.', () => {
          ui.modal = { type: 'appEditor', isNew: false, draft: Object.assign({}, app) };
          renderModals();
        });
        break;
      }
      case 'add-preset': {
        const preset = PRESET_APPS.find((p) => p.name === target.dataset.name);
        if (!preset) return;
        requireParentAuth('Mở khóa thêm ứng dụng', 'Xác nhận phụ huynh để thêm ứng dụng này.', () => {
          state.managedApps.push({
            id: uid(),
            name: preset.name,
            icon: preset.icon,
            color: preset.color,
            dailyLimitMinutes: preset.daily,
            sessionLimitMinutes: preset.session,
            isEnabled: true,
            isManuallyLocked: false,
            extraGrantedTodayMinutes: 0,
            extraGrantedDateKey: '',
            customGentleMessage: ''
          });
          saveState();
          render();
          showToast('✅', `Đã thêm ${preset.name} vào danh sách quản lý.`);
        });
        break;
      }
      case 'ed-icon':
        if (ui.modal?.type === 'appEditor') {
          syncEditorDraftFromDom();
          ui.modal.draft.icon = target.dataset.icon;
          renderModals();
        }
        break;
      case 'ed-color':
        if (ui.modal?.type === 'appEditor') {
          syncEditorDraftFromDom();
          ui.modal.draft.color = target.dataset.color;
          renderModals();
        }
        break;
      case 'save-app-editor':
        if (ui.modal?.type === 'appEditor') {
          syncEditorDraftFromDom();
          const d = ui.modal.draft;
          d.name = (d.name || '').trim();
          if (!d.name) {
            showToast('⚠️', 'Vui lòng nhập tên ứng dụng.');
            return;
          }
          d.dailyLimitMinutes = Math.max(5, Number(d.dailyLimitMinutes) || 45);
          d.sessionLimitMinutes = Math.max(5, Math.min(Number(d.sessionLimitMinutes) || 15, d.dailyLimitMinutes));
          const idx = state.managedApps.findIndex((a) => a.id === d.id);
          if (idx >= 0) state.managedApps[idx] = d;
          else state.managedApps.push(d);
          ui.modal = null;
          saveState();
          render();
          showToast('✅', `Đã lưu thiết lập cho ${d.name}.`);
        }
        break;
      case 'delete-app-editor': {
        const id = target.dataset.id;
        if (state.activeSession?.appID === id) stopActiveSession(false);
        state.managedApps = state.managedApps.filter((a) => a.id !== id);
        ui.modal = null;
        saveState();
        render();
        break;
      }
      case 'copy-app-link': {
        const app = state.managedApps.find((a) => a.id === target.dataset.id);
        if (!app) return;
        const url = `${window.location.origin}${window.location.pathname}?action=check&app=${encodeURIComponent(app.name)}`;
        copyToClipboard(url, `Đã sao chép link Phím tắt cho ${app.name}!`);
        break;
      }

      // Reports & Stars
      case 'report-subtab':
        ui.reportSubTab = target.dataset.sub;
        render();
        break;
      case 'breakdown-mode':
        ui.weeklyBreakdown = target.dataset.weekly === 'true';
        render();
        break;
      case 'bonus-star':
        requireParentAuth('Thưởng sao cho bé', 'Xác nhận phụ huynh để tặng thêm sao thưởng.', () => {
          awardStars(1, 'Bố mẹ khen thưởng bé ngoan');
          render();
        });
        break;
      case 'open-add-reward':
        requireParentAuth('Thêm quà thưởng', 'Xác nhận phụ huynh để thêm phần quà gia đình.', () => {
          ui.modal = { type: 'addReward' };
          renderModals();
        });
        break;
      case 'confirm-add-reward': {
        const title = (document.getElementById('rw-title')?.value || '').trim();
        const cost = Math.max(1, Number(document.getElementById('rw-cost')?.value) || 5);
        if (!title) return;
        state.starState.rewards.push({ id: uid(), title, icon: '🎁', starCost: cost, timesRedeemed: 0 });
        ui.modal = null;
        saveState();
        render();
        break;
      }
      case 'redeem-reward': {
        const id = target.dataset.id;
        const rw = state.starState.rewards.find((r) => r.id === id);
        if (!rw || state.starState.balance < rw.starCost) return;
        requireParentAuth('Đổi quà cho bé', `Xác nhận phụ huynh đổi ${rw.starCost} ⭐ lấy "${rw.title}".`, () => {
          state.starState.balance -= rw.starCost;
          rw.timesRedeemed += 1;
          state.starState.transactions.unshift({
            id: uid(), dateMs: Date.now(), delta: -rw.starCost, reason: `Đổi quà: ${rw.title}`
          });
          saveState();
          burstStarConfetti();
          render();
          showToast('🎁', `Chúc mừng ${state.settings.childName} đã đổi quà: ${rw.title}!`);
        });
        break;
      }

      // Settings & Chimes
      case 'unlock-settings':
        ui.modal = {
          type: 'pin',
          title: 'Mở khóa Cài đặt',
          subtitle: 'Khu vực này dành riêng cho phụ huynh.',
          pin: '',
          error: '',
          onSuccess: () => {
            ui.settingsUnlocked = true;
            ui.modal = null;
            render();
          }
        };
        renderModals();
        break;
      case 'lock-settings':
        ui.settingsUnlocked = false;
        render();
        break;
      case 'select-chime':
        state.settings.selectedChime = target.dataset.chime;
        saveState();
        playChime(target.dataset.chime);
        render();
        break;
      case 'preview-chime':
        playChime(target.dataset.chime);
        break;
      case 'request-notif':
        if ('Notification' in window) {
          Notification.requestPermission().then((res) => {
            showToast(res === 'granted' ? '🔔' : 'ℹ️', res === 'granted' ? 'Đã bật thông báo dịu nhẹ!' : 'Bạn có thể bật thông báo trong Cài đặt Safari/iPadOS.');
            render();
          });
        }
        break;
      case 'preview-shield': {
        const sample = state.managedApps[0] || {
          id: 'sample', name: 'YouTube Kids', icon: '📺', color: '#EF4444',
          dailyLimitMinutes: 45, sessionLimitMinutes: 15, customGentleMessage: ''
        };
        ui.shield = { app: sample, reason: 'sessionEnded' };
        if (state.settings.enableGentleSound) playChime('gentle_lullaby');
        renderOverlays();
        break;
      }
      case 'open-shortcuts-guide':
        ui.modal = { type: 'shortcuts' };
        renderModals();
        break;
      case 'open-change-pin':
        ui.modal = { type: 'changePin', error: '' };
        renderModals();
        break;
      case 'confirm-change-pin': {
        const p1 = (document.getElementById('cp-pin1')?.value || '').replace(/\D/g, '');
        const p2 = (document.getElementById('cp-pin2')?.value || '').replace(/\D/g, '');
        if (p1.length !== 4) {
          ui.modal.error = 'Mã PIN phải gồm đúng 4 chữ số.';
          renderModals();
          return;
        }
        if (p1 !== p2) {
          ui.modal.error = 'Hai lần nhập PIN chưa khớp.';
          renderModals();
          return;
        }
        state.settings.parentPinHash = simpleHashPin(p1);
        saveState();
        ui.modal = null;
        renderModals();
        showToast('🔑', 'Đã cập nhật mã PIN phụ huynh thành công!');
        break;
      }
      case 'copy-text':
        copyToClipboard(target.dataset.text, 'Đã sao chép đường dẫn vào bộ nhớ tạm!');
        break;

      // PIN Keypad
      case 'pin-digit': {
        if (!ui.modal || ui.modal.type !== 'pin' || ui.modal.pin.length >= 4) return;
        ui.modal.pin += target.dataset.digit;
        ui.modal.error = '';
        ui.modal.shake = false;
        if (ui.modal.pin.length === 4) {
          if (simpleHashPin(ui.modal.pin) === state.settings.parentPinHash) {
            const cb = ui.modal.onSuccess;
            ui.modal = null;
            renderModals();
            if (cb) cb();
            return;
          } else {
            ui.modal.error = 'Mã PIN chưa đúng (mặc định: 1234).';
            ui.modal.shake = true;
            renderModals();
            setTimeout(() => {
              if (ui.modal && ui.modal.type === 'pin') {
                ui.modal.pin = '';
                ui.modal.shake = false;
                renderModals();
              }
            }, 380);
            return;
          }
        }
        renderModals();
        break;
      }
      case 'pin-back':
        if (ui.modal?.type === 'pin' && ui.modal.pin.length > 0) {
          ui.modal.pin = ui.modal.pin.slice(0, -1);
          ui.modal.error = '';
          renderModals();
        }
        break;

      // Safe YouTube Theater Actions
      case 'go-theater':
        ui.activeTab = 'theater';
        render();
        break;
      case 'filter-video-cat':
        ui.theaterCategory = target.dataset.cat || 'Tất cả';
        render();
        break;
      case 'open-video': {
        const video = state.safeVideos.find((v) => v.id === target.dataset.id);
        if (video) openTheaterVideo(video);
        break;
      }
      case 'close-theater':
        stopTheaterIframe();
        ui.theaterVideo = null;
        if (state.activeSession) {
          stopActiveSession(false);
        }
        render();
        break;
      case 'theater-stop-reward':
        stopTheaterIframe();
        ui.theaterVideo = null;
        if (state.activeSession) {
          stopActiveSession(true);
        }
        render();
        break;
      case 'open-add-video':
        requireParentAuth('Thêm video cho bé', 'Xác nhận phụ huynh để thêm video hoặc playlist YouTube an toàn.', () => {
          ui.modal = { type: 'addVideo', url: '', title: '', category: 'Hoạt hình', error: '' };
          renderModals();
        });
        break;
      case 'confirm-add-video': {
        const urlVal = (document.getElementById('vid-url')?.value || '').trim();
        const titleVal = (document.getElementById('vid-title')?.value || '').trim();
        const catVal = document.getElementById('vid-cat')?.value || 'Hoạt hình';
        const parsed = parseYouTubeInput(urlVal);
        if (!parsed) {
          ui.modal = { type: 'addVideo', url: urlVal, title: titleVal, category: catVal, error: 'Đường dẫn YouTube chưa đúng. Hãy dán link video hoặc playlist YouTube.' };
          renderModals();
          return;
        }
        const finalTitle = titleVal || (parsed.playlistId && !parsed.videoId ? 'Danh sách phát YouTube cho bé' : 'Video YouTube mới cho bé');
        state.safeVideos.unshift({
          id: uid(),
          title: finalTitle,
          videoId: parsed.videoId,
          playlistId: parsed.playlistId,
          category: catVal
        });
        ui.modal = null;
        saveState();
        render();
        showToast('🎬', `Đã thêm "${finalTitle}" vào Góc Xem của bé!`);
        break;
      }
      case 'delete-video': {
        const vidId = target.dataset.id;
        requireParentAuth('Xóa video khỏi Góc Xem', 'Xác nhận phụ huynh để xóa video này khỏi danh sách.', () => {
          state.safeVideos = state.safeVideos.filter((v) => v.id !== vidId);
          saveState();
          render();
          showToast('🗑️', 'Đã xóa video khỏi Góc Xem.');
        });
        break;
      }

      case 'close-modal':
        ui.modal = null;
        renderModals();
        break;
      case 'backdrop-close':
        if (e.target.classList.contains('modal-backdrop')) {
          ui.modal = null;
          renderModals();
        }
        break;
    }
  });

  // Keyboard support for PIN modal (iPad keyboard / desktop)
  document.addEventListener('keydown', (e) => {
    if (!ui.modal) return;
    if (e.key === 'Escape') {
      ui.modal = null;
      renderModals();
      return;
    }
    if (ui.modal.type === 'pin') {
      if (/^[0-9]$/.test(e.key)) {
        const btn = document.querySelector(`[data-action="pin-digit"][data-digit="${e.key}"]`);
        if (btn) btn.click();
      } else if (e.key === 'Backspace') {
        const btn = document.querySelector('[data-action="pin-back"]');
        if (btn) btn.click();
      }
    }
  });

  // Live Input & Slider Handling
  document.addEventListener('input', (e) => {
    const t = e.target;
    if (t.id === 'vid-url' && ui.modal?.type === 'addVideo') {
      const parsed = parseYouTubeInput(t.value);
      const hintEl = document.getElementById('vid-url-hint');
      if (parsed) {
        if (hintEl) {
          hintEl.textContent = parsed.playlistId && !parsed.videoId
            ? '✅ Đã nhận diện danh sách phát (Playlist) YouTube!'
            : '✅ Đã nhận diện link YouTube hợp lệ!';
          hintEl.style.color = '#047857';
        }
        const titleInput = document.getElementById('vid-title');
        if (parsed.videoId && titleInput && !titleInput.value.trim()) {
          const oembedUrl = `https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=${parsed.videoId}&format=json`;
          fetch(oembedUrl)
            .then((r) => (r.ok ? r.json() : null))
            .then((data) => {
              const curTitle = document.getElementById('vid-title');
              if (data && data.title && curTitle && !curTitle.value.trim()) {
                curTitle.value = data.title;
              }
            })
            .catch(() => {});
        }
      } else if (hintEl) {
        hintEl.textContent = 'Hỗ trợ link video, Shorts, youtu.be và danh sách phát (playlist).';
        hintEl.style.color = '';
      }
    } else if (t.id === 'ed-daily' && ui.modal?.type === 'appEditor') {
      const daily = Math.max(5, Number(t.value));
      ui.modal.draft.dailyLimitMinutes = daily;
      const sessSlider = document.getElementById('ed-session');
      if (sessSlider) {
        sessSlider.max = String(daily);
        if (ui.modal.draft.sessionLimitMinutes > daily) {
          ui.modal.draft.sessionLimitMinutes = daily;
          sessSlider.value = String(daily);
        }
      }
      const dv = document.getElementById('ed-daily-val');
      const sv = document.getElementById('ed-session-val');
      const sum = document.getElementById('ed-summary');
      if (dv) dv.textContent = `${daily} phút`;
      if (sv) sv.textContent = `${ui.modal.draft.sessionLimitMinutes} phút`;
      if (sum) sum.textContent = `ℹ️ ${budgetSummaryText(daily, ui.modal.draft.sessionLimitMinutes)}`;
    } else if (t.id === 'ed-session' && ui.modal?.type === 'appEditor') {
      const sess = Math.max(5, Math.min(Number(t.value), ui.modal.draft.dailyLimitMinutes));
      ui.modal.draft.sessionLimitMinutes = sess;
      const sv = document.getElementById('ed-session-val');
      const sum = document.getElementById('ed-summary');
      if (sv) sv.textContent = `${sess} phút`;
      if (sum) sum.textContent = `ℹ️ ${budgetSummaryText(ui.modal.draft.dailyLimitMinutes, sess)}`;
    } else if (t.dataset.settingNum) {
      const key = t.dataset.settingNum;
      state.settings[key] = Number(t.value);
      saveState();
      const lbl = document.getElementById('global-cap-label');
      if (lbl) lbl.textContent = `${t.value} phút`;
    } else if (t.dataset.setting) {
      state.settings[t.dataset.setting] = t.value;
      saveState();
    }
  });

  document.addEventListener('change', (e) => {
    const t = e.target;
    if (t.dataset.settingBool) {
      state.settings[t.dataset.settingBool] = t.checked;
      saveState();
      render();
    } else if (t.dataset.setting === 'deviceMode') {
      state.settings.deviceMode = t.value;
      saveState();
      render();
    } else if (t.dataset.action === 'extra-toggle-cap' && ui.modal?.type === 'extraTime') {
      ui.modal.extendDaily = t.checked;
      renderModals();
    }
  });

  function syncEditorDraftFromDom() {
    if (!ui.modal || ui.modal.type !== 'appEditor') return;
    const nameEl = document.getElementById('ed-name');
    const msgEl = document.getElementById('ed-msg');
    if (nameEl) ui.modal.draft.name = nameEl.value;
    if (msgEl) ui.modal.draft.customGentleMessage = msgEl.value;
  }

  function copyToClipboard(text, successMsg) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text)
        .then(() => showToast('📋', successMsg))
        .catch(() => fallbackCopy(text, successMsg));
    } else {
      fallbackCopy(text, successMsg);
    }
  }

  function fallbackCopy(text, successMsg) {
    const ta = document.createElement('textarea');
    ta.value = text;
    ta.style.position = 'fixed';
    ta.style.opacity = '0';
    document.body.appendChild(ta);
    ta.select();
    try { document.execCommand('copy'); showToast('📋', successMsg); } catch {}
    ta.remove();
  }

  // ---------- Service Worker Registration & Boot ----------
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('./sw.js').catch(() => {});
    });
  }

  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') {
      if (reconcileActiveSession()) render();
      else updateLiveTick();
    }
  });

  reconcileActiveSession();
  handleDeepLinks();
  render();
  setInterval(updateLiveTick, 1000);
})();

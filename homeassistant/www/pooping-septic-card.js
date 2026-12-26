/**
 * PooPing Septic Tank Card — Minimal Glassmorphic Animated Lovelace Card
 * Zero-dependency custom Web Component for Home Assistant.
 *
 * Installation:
 *   1. Copy this file to /config/www/pooping-septic-card.js
 *   2. Add Lovelace resource: /local/pooping-septic-card.js (type: JavaScript Module)
 *   3. Add card to dashboard:
 *        type: custom:pooping-septic-card
 */

(() => {
const CARD_VERSION = "2.1.0";

const DEFAULT_ENTITIES = {
  fill_level: "sensor.pooping_septic_fill_level",
  volume: "sensor.pooping_septic_volume",
  remaining_space: "sensor.pooping_septic_remaining_space",
  level_change: "sensor.pooping_septic_level_change",
  status: "sensor.pooping_septic_status",
  rapid_fill_alert: "binary_sensor.pooping_septic_rapid_fill_alert",
  sensor_cleaning_needed: "binary_sensor.pooping_septic_sensor_cleaning_needed",
  battery_low: "binary_sensor.pooping_septic_battery_low",
  gateway_connected: "binary_sensor.pooping_septic_gateway_connected",
};

const VIEW_H = 220;

const STYLES = `
  :host {
    display: block;
    --ps-rgb: 20, 184, 166;
    --ps-deep-rgb: 13, 118, 112;
    --ps-bright: #2dd4bf;
    --ps-wave-front: 5.5s;
    --ps-wave-back: 8.5s;
    --ps-bg: rgba(16, 22, 33, 0.64);
    --ps-border: rgba(255, 255, 255, 0.13);
    --ps-highlight: rgba(255, 255, 255, 0.24);
    --ps-text: var(--primary-text-color, #f8fafc);
    --ps-muted: var(--secondary-text-color, rgba(226, 232, 240, 0.72));
    --ps-shadow: 0 12px 34px -10px rgba(0, 0, 0, 0.45);
  }

  :host([theme-mode="light"]) {
    --ps-bg: rgba(255, 255, 255, 0.68);
    --ps-border: rgba(15, 23, 42, 0.10);
    --ps-highlight: rgba(255, 255, 255, 0.92);
    --ps-text: var(--primary-text-color, #0f172a);
    --ps-muted: var(--secondary-text-color, rgba(15, 23, 42, 0.62));
    --ps-shadow: 0 10px 28px -10px rgba(15, 23, 42, 0.16);
  }

  ha-card {
    display: block;
    position: relative;
    overflow: hidden;
    width: 100%;
    height: var(--ps-height, 220px);
    box-sizing: border-box;
    border-radius: var(--ha-card-border-radius, 22px);
    background:
      radial-gradient(
        115% 90% at 50% 108%,
        rgba(var(--ps-rgb), 0.22) 0%,
        rgba(var(--ps-rgb), 0.04) 52%,
        transparent 78%
      ),
      var(--ps-bg);
    backdrop-filter: blur(22px) saturate(150%);
    -webkit-backdrop-filter: blur(22px) saturate(150%);
    border: 1px solid var(--ps-border);
    box-shadow:
      inset 0 1px 0 0 var(--ps-highlight),
      var(--ps-shadow);
    color: var(--ps-text);
    font-family: var(--paper-font-body1_-_font-family, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif);
    cursor: pointer;
    user-select: none;
    -webkit-tap-highlight-color: transparent;
    transition: border-color 0.45s ease, box-shadow 0.45s ease;
  }

  ha-card:hover {
    border-color: rgba(var(--ps-rgb), 0.38);
  }

  ha-card.alert {
    border-color: rgba(var(--ps-rgb), 0.52);
    box-shadow:
      inset 0 1px 0 0 rgba(var(--ps-rgb), 0.35),
      0 0 28px -8px rgba(var(--ps-rgb), 0.38),
      var(--ps-shadow);
  }

  ha-card.stale .liquid-svg {
    filter: saturate(0.2) opacity(0.65);
  }

  /* Full-bleed animated liquid background */
  .liquid-svg {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
    display: block;
    transition: filter 0.4s ease;
  }

  .liquid-level {
    transition: transform 1.2s cubic-bezier(0.22, 1, 0.36, 1);
    will-change: transform;
  }

  .wave-back {
    animation: slide-back var(--ps-wave-back) linear infinite;
    will-change: transform;
  }

  .wave-front {
    animation: slide-front var(--ps-wave-front) linear infinite;
    will-change: transform;
  }

  .bubble {
    fill: rgba(255, 255, 255, 0.44);
    transform-box: fill-box;
    transform-origin: center;
    animation: bubble-rise var(--b-dur, 6s) ease-in infinite;
    animation-delay: var(--b-delay, 0s);
    will-change: transform, opacity;
  }

  .threshold-line {
    stroke: url(#thresh-grad);
    stroke-width: 1.1;
    stroke-dasharray: 4 5;
    opacity: 0.7;
    transition: opacity 0.4s ease, stroke-width 0.4s ease;
  }

  .threshold-line.breached {
    stroke: rgba(254, 202, 202, 0.85);
    stroke-width: 1.5;
    opacity: 1;
  }

  /* Foreground glass UI layer */
  .content {
    position: relative;
    z-index: 2;
    height: 100%;
    padding: 16px 18px;
    box-sizing: border-box;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
  }

  .top-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 10px;
  }

  .label {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    font-size: 13.5px;
    font-weight: 600;
    letter-spacing: -0.01em;
    color: var(--ps-text);
    text-shadow: 0 1px 10px rgba(0, 0, 0, 0.18);
  }

  .dot {
    width: 8px;
    height: 8px;
    border-radius: 50%;
    background: var(--ps-bright);
    box-shadow: 0 0 10px rgba(var(--ps-rgb), 0.9);
    animation: breathe 3s ease-in-out infinite;
  }

  .dot.alert {
    animation: pulse 1.2s ease-in-out infinite;
  }

  .dot.offline {
    background: #64748b;
    box-shadow: none;
    animation: none;
  }

  .badge {
    display: inline-flex;
    align-items: center;
    padding: 4px 10px;
    border-radius: 999px;
    font-size: 11px;
    font-weight: 600;
    letter-spacing: 0.01em;
    backdrop-filter: blur(10px);
    -webkit-backdrop-filter: blur(10px);
    background: rgba(15, 23, 42, 0.32);
    border: 1px solid rgba(255, 255, 255, 0.16);
    color: var(--ps-text);
    font-variant-numeric: tabular-nums;
  }

  :host([theme-mode="light"]) .badge {
    background: rgba(255, 255, 255, 0.65);
    border-color: rgba(15, 23, 42, 0.10);
  }

  .badge.warn {
    background: rgba(245, 158, 11, 0.24);
    border-color: rgba(245, 158, 11, 0.55);
    color: #fde68a;
  }

  :host([theme-mode="light"]) .badge.warn {
    color: #92400e;
  }

  .badge.danger {
    background: rgba(239, 68, 68, 0.28);
    border-color: rgba(248, 113, 113, 0.65);
    color: #fecaca;
    animation: pulse 1.3s ease-in-out infinite;
  }

  :host([theme-mode="light"]) .badge.danger {
    color: #991b1b;
  }

  .badge.hidden {
    display: none;
  }

  .center {
    text-align: center;
    padding: 4px 0;
  }

  .pct {
    display: inline-flex;
    align-items: baseline;
    gap: 1px;
    line-height: 1;
    font-variant-numeric: tabular-nums;
    text-shadow: 0 2px 18px rgba(0, 0, 0, 0.24);
  }

  :host([theme-mode="light"]) .pct {
    text-shadow: 0 1px 12px rgba(255, 255, 255, 0.65);
  }

  .pct-num {
    font-size: 52px;
    font-weight: 740;
    letter-spacing: -0.04em;
  }

  .pct-sym {
    font-size: 22px;
    font-weight: 600;
    opacity: 0.85;
  }

  .bottom-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 10px;
    font-size: 12px;
    font-weight: 550;
    color: var(--ps-muted);
    font-variant-numeric: tabular-nums;
    text-shadow: 0 1px 8px rgba(0, 0, 0, 0.22);
  }

  :host([theme-mode="light"]) .bottom-row {
    text-shadow: 0 1px 8px rgba(255, 255, 255, 0.6);
  }

  .bottom-row strong {
    color: var(--ps-text);
    font-weight: 650;
  }

  @keyframes slide-front {
    from { transform: translateX(0px); }
    to   { transform: translateX(-200px); }
  }

  @keyframes slide-back {
    from { transform: translateX(-240px); }
    to   { transform: translateX(0px); }
  }

  @keyframes bubble-rise {
    0%   { transform: translateY(150px) scale(0.55); opacity: 0; }
    16%  { opacity: 0.55; }
    82%  { opacity: 0.38; }
    100% { transform: translateY(8px) scale(1.12); opacity: 0; }
  }

  @keyframes breathe {
    0%, 100% { opacity: 1; transform: scale(1); }
    50%      { opacity: 0.55; transform: scale(0.88); }
  }

  @keyframes pulse {
    0%, 100% { opacity: 1; }
    50%      { opacity: 0.5; }
  }

  @media (prefers-reduced-motion: reduce) {
    .wave-front, .wave-back, .bubble, .dot, .badge {
      animation: none !important;
    }
  }
`;

const TEMPLATE = `
  <style>${STYLES}</style>
  <ha-card id="card" title="Tap for fill history">
    <svg class="liquid-svg" viewBox="0 0 400 ${VIEW_H}" preserveAspectRatio="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
      <defs>
        <linearGradient id="liq-front" x1="0" y1="0" x2="0" y2="1">
          <stop id="stop-f1" offset="0%" stop-color="#14b8a6" stop-opacity="0.82" />
          <stop id="stop-f2" offset="48%" stop-color="#14b8a6" stop-opacity="0.64" />
          <stop id="stop-f3" offset="100%" stop-color="#0d7670" stop-opacity="0.90" />
        </linearGradient>
        <linearGradient id="liq-back" x1="0" y1="0" x2="0" y2="1">
          <stop id="stop-b1" offset="0%" stop-color="#2dd4bf" stop-opacity="0.38" />
          <stop id="stop-b2" offset="100%" stop-color="#0d7670" stop-opacity="0.52" />
        </linearGradient>
        <linearGradient id="sheen" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stop-color="#ffffff" stop-opacity="0.14" />
          <stop offset="35%" stop-color="#ffffff" stop-opacity="0.02" />
          <stop offset="100%" stop-color="#ffffff" stop-opacity="0" />
        </linearGradient>
        <linearGradient id="thresh-grad" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="400" y2="0">
          <stop offset="0%" stop-color="#f87171" stop-opacity="0" />
          <stop offset="28%" stop-color="#f87171" stop-opacity="0" />
          <stop offset="40%" stop-color="#f87171" stop-opacity="0.55" />
          <stop offset="60%" stop-color="#f87171" stop-opacity="0.55" />
          <stop offset="72%" stop-color="#f87171" stop-opacity="0" />
          <stop offset="100%" stop-color="#f87171" stop-opacity="0" />
        </linearGradient>
      </defs>

      <!-- Animated 2-layer parallax liquid -->
      <g id="liquid-level" class="liquid-level" style="transform: translateY(110px);">
        <path class="wave-back" fill="url(#liq-back)"
          d="M 0 3 Q 60 -12 120 3 T 240 3 T 360 3 T 480 3 T 600 3 T 720 3 L 720 260 L 0 260 Z" />

        <g class="wave-front">
          <path fill="url(#liq-front)"
            d="M 0 0 Q 50 -10 100 0 T 200 0 T 300 0 T 400 0 T 500 0 T 600 0 T 700 0 T 800 0 L 800 260 L 0 260 Z" />
          <path fill="none" stroke="rgba(255, 255, 255, 0.48)" stroke-width="1.7"
            d="M 0 0 Q 50 -10 100 0 T 200 0 T 300 0 T 400 0 T 500 0 T 600 0 T 700 0 T 800 0" />
        </g>

        <!-- Delicate rising bubbles clipped below surface -->
        <circle class="bubble" cx="46"  cy="0" r="2.6" style="--b-dur: 5.4s; --b-delay: -0.7s" />
        <circle class="bubble" cx="104" cy="0" r="3.8" style="--b-dur: 6.9s; --b-delay: -3.2s" />
        <circle class="bubble" cx="164" cy="0" r="2.4" style="--b-dur: 5.1s; --b-delay: -1.6s" />
        <circle class="bubble" cx="222" cy="0" r="3.2" style="--b-dur: 6.3s; --b-delay: -4.4s" />
        <circle class="bubble" cx="276" cy="0" r="4.0" style="--b-dur: 7.4s; --b-delay: -2.1s" />
        <circle class="bubble" cx="326" cy="0" r="2.5" style="--b-dur: 5.7s; --b-delay: -3.8s" />
        <circle class="bubble" cx="368" cy="0" r="3.0" style="--b-dur: 6.1s; --b-delay: -1.1s" />
      </g>

      <!-- Subtle 85% alert threshold line -->
      <line id="threshold-line" class="threshold-line" x1="0" y1="33" x2="400" y2="33" />

      <!-- Soft glass sheen -->
      <rect x="0" y="0" width="400" height="${VIEW_H}" fill="url(#sheen)" />
    </svg>

    <div class="content">
      <div class="top-row">
        <div class="label">
          <span class="dot" id="dot"></span>
          <span id="title">Septic Tank</span>
        </div>
        <div class="badge hidden" id="badge"></div>
      </div>

      <div class="center">
        <div class="pct">
          <span class="pct-num" id="pct-num">--</span>
          <span class="pct-sym">%</span>
        </div>
      </div>

      <div class="bottom-row">
        <span id="vol-text"><strong>-- L</strong> filled</span>
        <span id="meta-text">-- L free</span>
      </div>
    </div>
  </ha-card>
`;

class PooPingSepticCard extends HTMLElement {
  constructor() {
    super();
    this.attachShadow({ mode: "open" });
    this._config = {
      title: "Septic Tank",
      alert_threshold: 85,
      height: 220,
      navigation_path: "",
      theme_mode: "auto",
      entities: { ...DEFAULT_ENTITIES },
    };
    this._hass = null;
    this._initialized = false;
    this._lastSig = null;
  }

  static getStubConfig() {
    return {
      title: "Septic Tank",
      alert_threshold: 85,
      height: 220,
    };
  }

  setConfig(config) {
    this._config = {
      title: "Septic Tank",
      alert_threshold: 85,
      height: 220,
      navigation_path: "",
      theme_mode: "auto",
      ...config,
      entities: {
        ...DEFAULT_ENTITIES,
        ...(config && config.entities ? config.entities : {}),
      },
    };

    if (this._initialized) {
      this._applyConfig();
      this._lastSig = null;
      this._update();
    }
  }

  connectedCallback() {
    if (!this._initialized) this._build();
    this._applyConfig();
    this._update();
  }

  set hass(hass) {
    this._hass = hass;
    if (!this._initialized) {
      this._build();
      this._applyConfig();
    }
    this._syncTheme();
    const sig = this._signature();
    if (sig !== this._lastSig) {
      this._lastSig = sig;
      this._update();
    }
  }

  getCardSize() {
    return 4;
  }

  getGridOptions() {
    return {
      columns: 12,
      min_columns: 6,
      rows: 4,
      min_rows: 3,
    };
  }

  _build() {
    this.shadowRoot.innerHTML = TEMPLATE;
    this._el = {
      card: this.shadowRoot.getElementById("card"),
      liquid: this.shadowRoot.getElementById("liquid-level"),
      threshold: this.shadowRoot.getElementById("threshold-line"),
      stopF1: this.shadowRoot.getElementById("stop-f1"),
      stopF2: this.shadowRoot.getElementById("stop-f2"),
      stopF3: this.shadowRoot.getElementById("stop-f3"),
      stopB1: this.shadowRoot.getElementById("stop-b1"),
      stopB2: this.shadowRoot.getElementById("stop-b2"),
      dot: this.shadowRoot.getElementById("dot"),
      title: this.shadowRoot.getElementById("title"),
      badge: this.shadowRoot.getElementById("badge"),
      pctNum: this.shadowRoot.getElementById("pct-num"),
      volText: this.shadowRoot.getElementById("vol-text"),
      metaText: this.shadowRoot.getElementById("meta-text"),
    };

    this._el.card.addEventListener("click", () => {
      if (this._config.navigation_path) {
        window.history.pushState(null, "", this._config.navigation_path);
        window.dispatchEvent(new CustomEvent("location-changed", { detail: { replace: false } }));
        return;
      }
      const entityId = this._config.entities.fill_level;
      if (!entityId) return;
      this.dispatchEvent(
        new CustomEvent("hass-more-info", {
          bubbles: true,
          composed: true,
          detail: { entityId },
        })
      );
    });

    this._initialized = true;
  }

  _applyConfig() {
    if (!this._el) return;
    this._el.title.textContent = this._config.title || "Septic Tank";
    this._el.card.title = this._config.navigation_path
      ? `Tap to open ${this._config.title || "Septic Tank"}`
      : "Tap for fill history";
    const h = Math.max(150, Math.min(360, Number(this._config.height) || 220));
    this.style.setProperty("--ps-height", `${h}px`);

    const thresh = Math.max(10, Math.min(98, Number(this._config.alert_threshold) || 85));
    const y = VIEW_H - (thresh / 100) * VIEW_H;
    this._el.threshold.setAttribute("y1", y.toFixed(1));
    this._el.threshold.setAttribute("y2", y.toFixed(1));
    this._syncTheme();
  }

  _syncTheme() {
    const mode = this._config.theme_mode || "auto";
    if (mode === "light" || mode === "dark") {
      this.setAttribute("theme-mode", mode);
      return;
    }
    const isDark =
      this._hass?.themes && typeof this._hass.themes.darkMode === "boolean"
        ? this._hass.themes.darkMode
        : window.matchMedia?.("(prefers-color-scheme: dark)").matches;
    this.setAttribute("theme-mode", isDark ? "dark" : "light");
  }

  _state(key) {
    const id = this._config.entities[key];
    return id && this._hass?.states ? this._hass.states[id] || null : null;
  }

  _num(key) {
    const s = this._state(key);
    if (!s || s.state === "unknown" || s.state === "unavailable") return null;
    const n = Number(s.state);
    return Number.isFinite(n) ? n : null;
  }

  _isOn(key) {
    return this._state(key)?.state === "on";
  }

  _signature() {
    if (!this._hass?.states) return "";
    return Object.keys(this._config.entities)
      .map((k) => `${k}:${this._state(k)?.state ?? ""}`)
      .join("|");
  }

  _palette(pct, isRapid, isStale) {
    if (isStale) {
      return { rgb: "100, 116, 139", color: "#64748b", deep: "#334155", bright: "#94a3b8" };
    }
    const thresh = Number(this._config.alert_threshold) || 85;
    if (isRapid || pct >= thresh) {
      return { rgb: "239, 68, 68", color: "#ef4444", deep: "#991b1b", bright: "#f87171" };
    }
    if (pct >= 75) {
      return { rgb: "249, 115, 22", color: "#f97316", deep: "#9a3412", bright: "#fb923c" };
    }
    if (pct >= 60) {
      return { rgb: "245, 158, 11", color: "#f59e0b", deep: "#92400e", bright: "#fbbf24" };
    }
    return { rgb: "20, 184, 166", color: "#14b8a6", deep: "#0d7670", bright: "#2dd4bf" };
  }

  _update() {
    if (!this._el || !this._hass) return;

    const fillRaw = this._num("fill_level");
    const fillPct = fillRaw !== null ? Math.max(0, Math.min(100, fillRaw)) : 0;
    const vol = this._num("volume");
    const rem = this._num("remaining_space");
    const delta = this._num("level_change");
    const status = (this._state("status")?.state || "ok").toLowerCase();

    const isRapid = this._isOn("rapid_fill_alert");
    const isClean = this._isOn("sensor_cleaning_needed");
    const isBatLow = this._isOn("battery_low");
    const gwObj = this._state("gateway_connected");
    const isStale =
      status === "stale" ||
      status === "unavailable" ||
      (gwObj !== null && gwObj.state !== "on");

    const thresh = Number(this._config.alert_threshold) || 85;
    const isHigh = fillPct >= thresh;

    // Color & wave energy
    const p = this._palette(fillPct, isRapid, isStale);
    this.style.setProperty("--ps-rgb", p.rgb);
    this.style.setProperty("--ps-bright", p.bright);
    this._el.stopF1.setAttribute("stop-color", p.color);
    this._el.stopF2.setAttribute("stop-color", p.color);
    this._el.stopF3.setAttribute("stop-color", p.deep);
    this._el.stopB1.setAttribute("stop-color", p.bright);
    this._el.stopB2.setAttribute("stop-color", p.deep);
    this.style.setProperty("--ps-wave-front", isStale ? "16s" : isRapid ? "2.4s" : "5.5s");
    this.style.setProperty("--ps-wave-back", isStale ? "22s" : isRapid ? "3.6s" : "8.5s");

    this._el.card.classList.toggle("alert", !isStale && (isHigh || isRapid));
    this._el.card.classList.toggle("stale", isStale);
    this._el.threshold.classList.toggle("breached", isHigh);
    this._el.dot.className = `dot ${isStale ? "offline" : isHigh || isRapid ? "alert" : ""}`.trim();

    // Liquid vertical position
    const surfaceY =
      fillPct <= 0.5
        ? VIEW_H + 12
        : fillPct >= 99.5
        ? -10
        : VIEW_H - (fillPct / 100) * VIEW_H;
    this._el.liquid.style.transform = `translateY(${surfaceY.toFixed(1)}px)`;

    // Top-right badge: only appears on alerts or notable change
    let badgeText = "";
    let badgeTone = "";
    if (isStale) {
      badgeText = "Offline";
    } else if (isRapid) {
      badgeText = delta !== null ? `Rapid fill +${Math.round(delta)} mm` : "Rapid fill";
      badgeTone = "danger";
    } else if (isHigh) {
      badgeText = "Pump soon";
      badgeTone = "danger";
    } else if (isClean) {
      badgeText = "Wipe sensor";
      badgeTone = "warn";
    } else if (isBatLow) {
      badgeText = "Low battery";
      badgeTone = "warn";
    } else if (delta !== null && delta !== 0) {
      badgeText = `${delta > 0 ? "+" : ""}${Math.round(delta)} mm`;
    }

    this._el.badge.textContent = badgeText;
    this._el.badge.className = `badge ${badgeTone} ${badgeText ? "" : "hidden"}`.trim();

    // Hero number & clean bottom volume line
    this._el.pctNum.textContent = fillRaw !== null ? fillPct.toFixed(1) : "--";
    this._el.volText.innerHTML =
      vol !== null ? `<strong>${Math.round(vol).toLocaleString()} L</strong> filled` : "-- L";
    this._el.metaText.textContent =
      rem !== null ? `${Math.round(rem).toLocaleString()} L free` : "";
  }
}

if (!customElements.get("pooping-septic-card")) {
  customElements.define("pooping-septic-card", PooPingSepticCard);
}

window.customCards = window.customCards || [];
if (!window.customCards.some((c) => c.type === "pooping-septic-card")) {
  window.customCards.push({
    type: "pooping-septic-card",
    name: "PooPing Septic Tank Card",
    description: "Minimal glassmorphic animated liquid card for PooPing septic tank level.",
    preview: true,
  });
}

console.info(
  `%c POOPING-SEPTIC-CARD %c v${CARD_VERSION} `,
  "color: #0f172a; background: #2dd4bf; font-weight: 700; border-radius: 4px 0 0 4px;",
  "color: #f1f5f9; background: #1e293b; font-weight: 600; border-radius: 0 4px 4px 0;"
);
})();

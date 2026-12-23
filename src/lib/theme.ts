// Single source of truth for the 5 dark color-theory themes, swatches, and chart tokens.
// Every palette maps to [data-theme="<id>"] CSS custom properties in src/index.css.

export const THEME_STORAGE_KEY = "atrium-theme";
export const DEFAULT_THEME = "obsidian" as const;

export type AppThemeId = "obsidian" | "pitch" | "slate" | "arctic" | "crimson";

export interface AppThemeOption {
  id: AppThemeId;
  name: string;
  subtitle: string;
  /** Preview swatches: [canvas, elevated surface, primary accent] */
  swatches: readonly [string, string, string];
}

export const APP_THEMES: readonly AppThemeOption[] = [
  {
    id: "obsidian",
    name: "Obsidian Ember",
    subtitle: "Charcoal & terracotta",
    swatches: ["#0B0C0F", "#14161C", "#E06D3B"],
  },
  {
    id: "pitch",
    name: "Pitch Black",
    subtitle: "True OLED black & silver",
    swatches: ["#000000", "#0C0C0E", "#F4F4F5"],
  },
  {
    id: "slate",
    name: "Midnight Cobalt",
    subtitle: "Deep navy & steel blue",
    swatches: ["#0A0E16", "#121824", "#3B82F6"],
  },
  {
    id: "arctic",
    name: "Arctic Cyan",
    subtitle: "Titanium graphite & ice cyan",
    swatches: ["#0B0D10", "#12161A", "#1AC8E8"],
  },
  {
    id: "crimson",
    name: "Crimson Carbon",
    subtitle: "Matte carbon & signal red",
    swatches: ["#0B0B0B", "#141414", "#EA2848"],
  },
] as const;

export const APP_THEME_IDS: AppThemeId[] = APP_THEMES.map((t) => t.id);

export const CHART_COLORS = {
  present: "#34d399", // emerald-400
  absent: "#f43f5e", // rose-500
  leave: "#f59e0b", // amber-500
  holiday: "#38bdf8", // sky-400
  primary: "hsl(var(--primary))",
  min: "#fb923c",
  avg: "hsl(var(--primary))",
  max: "#34d399",
  grid: "hsl(var(--border))",
  axis: "hsl(var(--muted-foreground))",
  tooltipBg: "hsl(var(--popover))",
  tooltipBorder: "hsl(var(--border))",
  tooltipText: "hsl(var(--popover-foreground))",
} as const;

export const theme = {
  colors: {
    primary: "hsl(var(--primary))",
    primaryLight: "hsl(var(--primary-soft))",
    primaryDark: "hsl(var(--primary-hover))",
    secondary: "hsl(var(--secondary))",
    secondaryLight: "hsl(var(--secondary-soft))",
    secondaryDark: "hsl(var(--secondary-hover))",
    accent: "hsl(var(--accent))",
    success: CHART_COLORS.present,
    warning: CHART_COLORS.leave,
    error: CHART_COLORS.absent,
    info: CHART_COLORS.holiday,
  },
  fonts: {
    body: "'Plus Jakarta Sans', 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif",
    heading:
      "'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif",
    mono: "'JetBrains Mono', ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace",
  },
  fontWeights: {
    light: 300,
    regular: 400,
    medium: 500,
    semibold: 600,
    bold: 700,
  },
  radii: {
    sm: "0.375rem",
    md: "0.5rem",
    lg: "0.75rem",
    xl: "1rem",
    "2xl": "1.25rem",
    full: "9999px",
  },
  shadows: {
    sm: "var(--shadow-elevation-1)",
    md: "var(--shadow-elevation-2)",
    lg: "var(--shadow-soft-lg)",
    xl: "var(--shadow-elevation-3)",
    soft: "var(--shadow-soft)",
    "soft-lg": "var(--shadow-soft-lg)",
    "elevation-1": "var(--shadow-elevation-1)",
    "elevation-2": "var(--shadow-elevation-2)",
    "elevation-3": "var(--shadow-elevation-3)",
    card: "var(--shadow-card)",
  },
  spacing: {
    0: "0",
    px: "1px",
    0.5: "0.125rem",
    1: "0.25rem",
    2: "0.5rem",
    3: "0.75rem",
    4: "1rem",
    5: "1.25rem",
    6: "1.5rem",
    8: "2rem",
    10: "2.5rem",
    12: "3rem",
    16: "4rem",
  },
  durations: {
    fast: "150ms",
    normal: "250ms",
    slow: "350ms",
    slower: "500ms",
  },
  easings: {
    default: "cubic-bezier(0.4, 0, 0.2, 1)",
    in: "cubic-bezier(0.4, 0, 1, 1)",
    out: "cubic-bezier(0, 0, 0.2, 1)",
    inOut: "cubic-bezier(0.4, 0, 0.2, 1)",
  },
  zIndices: {
    auto: "auto",
    0: "0",
    10: "10",
    20: "20",
    30: "30",
    40: "40",
    50: "50",
    dropdown: "1000",
    sticky: "1100",
    fixed: "1200",
    modal: "1300",
    popover: "1400",
    toast: "1500",
    tooltip: "1600",
  },
  breakpoints: {
    sm: "640px",
    md: "768px",
    lg: "1024px",
    xl: "1280px",
    "2xl": "1536px",
  },
  charts: CHART_COLORS,
} as const;

export default theme;

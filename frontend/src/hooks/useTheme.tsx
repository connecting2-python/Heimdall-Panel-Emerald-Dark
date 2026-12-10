import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import type { ReactNode } from 'react';
import { theme as antdTheme } from 'antd';
import type { ThemeConfig } from 'antd';

const STORAGE_DARK = 'dark-mode';
const STORAGE_ULTRA = 'isUltraDarkThemeEnabled';

function readBool(key: string, fallback: boolean): boolean {
  const raw = localStorage.getItem(key);
  if (raw === null) return fallback;
  return raw === 'true';
}

function applyDom(isDark: boolean, isUltra: boolean) {
  document.body.setAttribute('class', isDark ? 'dark' : 'light');
  if (isUltra) {
    document.documentElement.setAttribute('data-theme', 'ultra-dark');
  } else {
    document.documentElement.removeAttribute('data-theme');
  }
  const msg = document.getElementById('message');
  if (msg) msg.className = isDark ? 'dark' : 'light';
}

// module load so the document is in the right theme before React mounts.
const initialDark = readBool(STORAGE_DARK, true);
const initialUltra = readBool(STORAGE_ULTRA, false);
applyDom(initialDark, initialUltra);

/* ------------------------------------------------------------------ */
/* Heimdall emerald dark theme                                        */
/* ------------------------------------------------------------------ */

// Emerald accent family (A dark UI, a lighter hover tint, a deep press).
const EMERALD = '#10b981';
const EMERALD_LIGHT = '#34d399';
const EMERALD_DEEP = '#059669';

const DARK_SEED = {
  colorPrimary: EMERALD,
  colorPrimaryHover: EMERALD_LIGHT,
  colorPrimaryActive: EMERALD_DEEP,
  colorLink: EMERALD_LIGHT,
  colorInfo: EMERALD_LIGHT,
  borderRadius: 8,
};

const DARK_TOKENS = {
  colorBgBase: '#101418',
  colorBgLayout: '#101418',
  colorBgContainer: '#161b21',
  colorBgElevated: '#1e242c',
  colorBorder: 'rgba(255, 255, 255, 0.10)',
  colorBorderSecondary: 'rgba(255, 255, 255, 0.07)',
  colorSplit: 'rgba(255, 255, 255, 0.08)',
  colorFill: 'rgba(255, 255, 255, 0.10)',
  colorFillSecondary: 'rgba(255, 255, 255, 0.08)',
  colorFillTertiary: 'rgba(255, 255, 255, 0.05)',
  colorFillQuaternary: 'rgba(255, 255, 255, 0.03)',
};

const ULTRA_DARK_TOKENS = {
  colorBgBase: '#000',
  colorBgLayout: '#000',
  colorBgContainer: '#0a0d11',
  colorBgElevated: '#13171d',
  colorBorder: 'rgba(255, 255, 255, 0.08)',
  colorBorderSecondary: 'rgba(255, 255, 255, 0.05)',
  colorSplit: 'rgba(255, 255, 255, 0.06)',
  colorFill: 'rgba(255, 255, 255, 0.08)',
  colorFillSecondary: 'rgba(255, 255, 255, 0.06)',
  colorFillTertiary: 'rgba(255, 255, 255, 0.04)',
  colorFillQuaternary: 'rgba(255, 255, 255, 0.02)',
};

const DARK_LAYOUT_TOKENS = {
  bodyBg: '#101418',
  headerBg: '#0d1116',
  headerColor: '#ffffff',
  footerBg: '#101418',
  siderBg: '#0d1116',
  triggerBg: '#161b21',
  triggerColor: '#ffffff',
};

const ULTRA_DARK_LAYOUT_TOKENS = {
  bodyBg: '#000',
  headerBg: '#05070a',
  headerColor: '#ffffff',
  footerBg: '#000',
  siderBg: '#05070a',
  triggerBg: '#13171d',
  triggerColor: '#ffffff',
};

const DARK_MENU_TOKENS = {
  darkItemBg: '#0d1116',
  darkSubMenuItemBg: '#101418',
  darkPopupBg: '#1e242c',
  darkItemColor: 'rgba(255, 255, 255, 0.72)',
  darkItemHoverColor: '#ffffff',
  darkItemSelectedColor: '#ffffff',
  itemBorderRadius: 8,
  itemMarginInline: 8,
};

const ULTRA_DARK_MENU_TOKENS = {
  darkItemBg: '#05070a',
  darkSubMenuItemBg: '#000',
  darkPopupBg: '#13171d',
  darkItemColor: 'rgba(255, 255, 255, 0.70)',
  darkItemHoverColor: '#ffffff',
  darkItemSelectedColor: '#ffffff',
};

const DARK_CARD_TOKENS = {
  colorBorderSecondary: 'rgba(255, 255, 255, 0.08)',
  borderRadiusLG: 14,
};

const ULTRA_DARK_CARD_TOKENS = {
  colorBorderSecondary: 'rgba(255, 255, 255, 0.05)',
  borderRadiusLG: 14,
};

const STATISTIC_TOKENS = {
  contentFontSize: 17,
  titleFontSize: 11,
};

const DARK_COMPONENT_TOKENS = {
  Table: {
    headerBg: 'rgba(255, 255, 255, 0.04)',
    headerColor: 'rgba(255, 255, 255, 0.78)',
    headerSplitColor: 'transparent',
    rowHoverBg: 'rgba(255, 255, 255, 0.03)',
    borderColor: 'rgba(255, 255, 255, 0.08)',
    cellPaddingBlock: 12,
  },
  Button: {
    primaryShadow: 'none',
    defaultShadow: 'none',
    fontWeight: 500,
  },
  Modal: {
    contentBg: '#171c22',
    headerBg: 'transparent',
    titleFontSize: 16,
    borderRadiusLG: 14,
  },
  Drawer: {
    colorBgElevated: '#141a20',
  },
  Tabs: {
    itemSelectedColor: EMERALD_LIGHT,
    inkBarColor: EMERALD_LIGHT,
  },
  Dropdown: {
    borderRadiusLG: 10,
  },
  Popover: {
    borderRadiusLG: 10,
  },
  Tooltip: {
    colorBgSpotlight: '#1e242c',
  },
  Statistic: STATISTIC_TOKENS,
};

const ULTRA_DARK_COMPONENT_TOKENS = {
  ...DARK_COMPONENT_TOKENS,
  Modal: { ...DARK_COMPONENT_TOKENS.Modal, contentBg: '#0c0f13' },
  Drawer: { colorBgElevated: '#0a0d11' },
  Tooltip: { colorBgSpotlight: '#13171d' },
};

export function buildAntdThemeConfig(isDark: boolean, isUltra: boolean): ThemeConfig {
  if (!isDark) {
    return {
      algorithm: antdTheme.defaultAlgorithm,
      components: {
        Statistic: STATISTIC_TOKENS,
      },
    };
  }
  return {
    algorithm: antdTheme.darkAlgorithm,
    token: {
      ...DARK_SEED,
      ...(isUltra ? ULTRA_DARK_TOKENS : DARK_TOKENS),
    },
    components: {
      Layout: isUltra ? ULTRA_DARK_LAYOUT_TOKENS : DARK_LAYOUT_TOKENS,
      Menu: isUltra ? ULTRA_DARK_MENU_TOKENS : DARK_MENU_TOKENS,
      Card: isUltra ? ULTRA_DARK_CARD_TOKENS : DARK_CARD_TOKENS,
      ...(isUltra ? ULTRA_DARK_COMPONENT_TOKENS : DARK_COMPONENT_TOKENS),
    },
  };
}

export function pauseAnimationsUntilLeave(elementId: string): void {
  document.documentElement.setAttribute('data-theme-animations', 'off');
  const el = document.getElementById(elementId);
  if (!el) return;
  const restore = () => {
    document.documentElement.removeAttribute('data-theme-animations');
    el.removeEventListener('mouseleave', restore);
    el.removeEventListener('touchend', restore);
  };
  el.addEventListener('mouseleave', restore);
  el.addEventListener('touchend', restore);
}

interface ThemeContextValue {
  isDark: boolean;
  isUltra: boolean;
  toggleTheme: () => void;
  toggleUltra: () => void;
  antdThemeConfig: ThemeConfig;
}

const ThemeContext = createContext<ThemeContextValue | null>(null);

export function ThemeProvider({ children }: { children: ReactNode }) {
  const [isDark, setIsDark] = useState<boolean>(initialDark);
  const [isUltra, setIsUltra] = useState<boolean>(initialUltra);

  useEffect(() => {
    applyDom(isDark, isUltra);
    localStorage.setItem(STORAGE_DARK, String(isDark));
    localStorage.setItem(STORAGE_ULTRA, String(isUltra));
  }, [isDark, isUltra]);

  const toggleTheme = useCallback(() => setIsDark((v) => !v), []);
  const toggleUltra = useCallback(() => setIsUltra((v) => !v), []);

  const antdThemeConfig = useMemo(() => buildAntdThemeConfig(isDark, isUltra), [isDark, isUltra]);

  const value = useMemo<ThemeContextValue>(
    () => ({ isDark, isUltra, toggleTheme, toggleUltra, antdThemeConfig }),
    [isDark, isUltra, toggleTheme, toggleUltra, antdThemeConfig],
  );

  return <ThemeContext.Provider value={value}>{children}</ThemeContext.Provider>;
}

export function useTheme(): ThemeContextValue {
  const ctx = useContext(ThemeContext);
  if (!ctx) throw new Error('useTheme must be used inside <ThemeProvider>');
  return ctx;
}

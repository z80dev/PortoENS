import { useEffect, useState } from 'react'

type Theme = 'light' | 'dark'

const STORAGE_KEY = 'portoens-theme'

const getSystemTheme = (): Theme => {
  if (typeof window === 'undefined') return 'light'
  return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'
}

const getPreferredTheme = (): Theme => {
  if (typeof window === 'undefined') return 'light'

  const stored = window.localStorage.getItem(STORAGE_KEY)
  if (stored === 'light' || stored === 'dark') {
    return stored
  }

  return getSystemTheme()
}

export const useTheme = () => {
  const [theme, setTheme] = useState<Theme>(() => getPreferredTheme())
  const [hasExplicitPreference, setHasExplicitPreference] = useState<boolean>(() => {
    if (typeof window === 'undefined') return false
    const stored = window.localStorage.getItem(STORAGE_KEY)
    return stored === 'light' || stored === 'dark'
  })

  useEffect(() => {
    if (typeof document === 'undefined') return

    document.documentElement.dataset.theme = theme

    if (typeof window !== 'undefined') {
      if (hasExplicitPreference) {
        window.localStorage.setItem(STORAGE_KEY, theme)
      } else {
        window.localStorage.removeItem(STORAGE_KEY)
      }
    }
  }, [theme, hasExplicitPreference])

  useEffect(() => {
    if (typeof window === 'undefined') return
    const mediaQuery = window.matchMedia('(prefers-color-scheme: dark)')

    const handleChange = (event: MediaQueryListEvent) => {
      if (!hasExplicitPreference) {
        setTheme(event.matches ? 'dark' : 'light')
      }
    }

    mediaQuery.addEventListener('change', handleChange)
    return () => mediaQuery.removeEventListener('change', handleChange)
  }, [hasExplicitPreference])

  const toggleTheme = () => {
    setHasExplicitPreference(true)
    setTheme((previous) => (previous === 'dark' ? 'light' : 'dark'))
  }

  return {
    theme,
    setTheme: (next: Theme) => {
      setHasExplicitPreference(true)
      setTheme(next)
    },
    resetToSystem: () => {
      setHasExplicitPreference(false)
      setTheme(getSystemTheme())
    },
    toggleTheme,
  }
}

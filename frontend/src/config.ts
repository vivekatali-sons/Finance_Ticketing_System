interface AppConfig {
  apiBaseUrl: string
  portalUrl: string
  appName: string
}

let _config: AppConfig | null = null

export async function loadConfig(): Promise<AppConfig> {
  if (_config) return _config
  try {
    const res = await fetch('/config.json')
    _config = await res.json()
  } catch {
    _config = {
      apiBaseUrl: '/api',
      portalUrl: 'https://edp.ali-sons.com/pages/reroute/ticketingsystem',
      appName: 'Ali & Sons Ticketing System',
    }
  }
  return _config!
}

export function getConfig(): AppConfig {
  return _config || {
    apiBaseUrl: '/api',
    portalUrl: 'https://edp.ali-sons.com/pages/reroute/ticketingsystem',
    appName: 'Ali & Sons Ticketing System',
  }
}

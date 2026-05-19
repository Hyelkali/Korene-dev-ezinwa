import { useState, useRef, useEffect } from 'react'
import { Menu, LogOut, Settings, ChevronDown, Sun, Moon } from 'lucide-react'
import { Link, useLocation } from 'react-router-dom'
import { useAuthStore } from '@/store/authStore'
import { useUIStore } from '@/store/uiStore'
import { useAuth } from '@/hooks/useAuth'
import { getInitials, getRoleAccent, getRoleColor } from '@/lib/utils'
import { NotificationBell } from './NotificationBell'

interface HeaderProps {
  title: string
  onMenuClick?: () => void
}

function getBreadcrumb(pathname: string): string {
  const map: Record<string, string> = {
'/doctor': 'Dashboard', '/frontdesk': 'Dashboard', '/admin': 'Dashboard', '/manager': 'Dashboard',

    '/doctor/patients': 'Patients', '/frontdesk/patients': 'Patients', '/admin/patients': 'Patients',

    '/doctor/appointments': 'Appointments', '/frontdesk/appointments': 'Appointments',

    '/frontdesk/dispensing': 'Drug Dispensing', '/frontdesk/glasses-orders': 'Glasses Orders',

    '/admin/inventory': 'Inventory',
    '/admin/audit': 'Audit Logs', '/admin/reports': 'Reports',
    '/admin/payments': 'Payments', '/admin/summary': 'Daily Summary',
    '/admin/subscriptions': 'Subscriptions', '/manager/audit': 'Audit Logs',
  }
  return map[pathname] ?? pathname.split('/').filter(Boolean).map(s => s.split('-').map(w => w[0].toUpperCase() + w.slice(1)).join(' ')).join(' › ')
}

export function Header({ title, onMenuClick }: HeaderProps) {
  const { profile } = useAuthStore()
  const { theme, toggleTheme } = useUIStore()
  const { logout } = useAuth()
  const { pathname } = useLocation()
  const accent = getRoleAccent(profile?.role ?? 'frontdesk')
  const [menuOpen, setMenuOpen] = useState(false)
  const menuRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const handler = (e: MouseEvent) => {
      if (menuRef.current && !menuRef.current.contains(e.target as Node)) setMenuOpen(false)
    }
    document.addEventListener('mousedown', handler)
    return () => document.removeEventListener('mousedown', handler)
  }, [])

  const pageTitle = getBreadcrumb(pathname)

  return (
    <header className="h-16 bg-background border-b border-border flex items-center justify-between px-4 sm:px-6 flex-shrink-0 backdrop-blur-sm bg-background/95">
      <div className="flex items-center gap-3 sm:gap-4 min-w-0 flex-1">
        <button onClick={onMenuClick} className="lg:hidden p-2 rounded-xl hover:bg-accent text-muted-foreground flex-shrink-0 transition-colors" aria-label="Menu">
          <Menu className="w-5 h-5" />
        </button>
        <div className="min-w-0 flex-1">
          <h1 className="text-base sm:text-lg font-semibold text-foreground truncate">{pageTitle}</h1>
          <p className="text-xs text-muted-foreground hidden sm:block">
            {new Date().toLocaleDateString('en-NG', { weekday: 'long', day: 'numeric', month: 'long' })}
          </p>
        </div>
      </div>

      <div className="flex items-center gap-1.5 sm:gap-3 flex-shrink-0">
        <button onClick={toggleTheme} className="p-2 rounded-xl hover:bg-accent text-muted-foreground transition-colors duration-200" aria-label="Toggle theme">
          {theme === 'light' ? <Moon className="w-5 h-5" /> : <Sun className="w-5 h-5" />}
        </button>
        {/* Notifications */}
        <NotificationBell />

        {/* User menu */}
        <div className="relative" ref={menuRef}>
          <button onClick={() => setMenuOpen(!menuOpen)}
            className="flex items-center gap-2 pl-2 pr-2.5 py-1.5 rounded-xl hover:bg-accent transition-colors duration-200">
            <div className="w-8 h-8 rounded-lg flex items-center justify-center text-xs font-bold text-primary-foreground flex-shrink-0 shadow-sm"
              style={{ backgroundColor: accent }}>
              {getInitials(profile?.full_name ?? 'U')}
            </div>
            <div className="hidden sm:block text-left">
              <p className="text-xs font-semibold text-foreground leading-tight truncate max-w-[90px]">{profile?.full_name}</p>
              <span className={`text-[10px] capitalize font-medium ${getRoleColor(profile?.role ?? '')}`}>{profile?.role}</span>
            </div>
            <ChevronDown className={`w-3.5 h-3.5 text-muted-foreground hidden sm:block transition-transform duration-200 ${menuOpen ? 'rotate-180' : ''}`} />
          </button>

          {menuOpen && (
            <div className="absolute right-0 top-full mt-3 w-52 bg-card border border-border rounded-2xl shadow-xl z-50 overflow-hidden backdrop-blur-sm bg-card/95 animate-in fade-in zoom-in-95 duration-200">
              <div className="px-4 py-3.5 border-b border-border bg-muted/50">
                <p className="text-xs font-semibold text-foreground truncate">{profile?.full_name}</p>
                <p className="text-xs text-muted-foreground capitalize mt-0.5">{profile?.role}</p>
              </div>
              <div className="p-2">
                <Link to="/settings" onClick={() => setMenuOpen(false)}
                  className="flex items-center gap-3 px-3 py-2.5 text-sm text-foreground hover:bg-accent rounded-xl transition-colors duration-200">
                  <Settings className="w-4 h-4 text-muted-foreground" />
                  <span>Settings</span>
                </Link>
                <button onClick={() => { setMenuOpen(false); logout() }}
                  className="flex items-center gap-3 w-full px-3 py-2.5 text-sm text-destructive hover:bg-destructive/10 rounded-xl transition-colors duration-200">
                  <LogOut className="w-4 h-4" />
                  <span>Sign Out</span>
                </button>
              </div>
            </div>
          )}
        </div>
      </div>
    </header>
  )
}

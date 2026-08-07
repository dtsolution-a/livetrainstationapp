import { useState } from 'react'
import PhoneFrame from './components/PhoneFrame'
import BottomNav from './components/BottomNav'
import HomeScreen from './screens/HomeScreen'
import SearchScreen from './screens/SearchScreen'
import LiveScreen from './screens/LiveScreen'
import BookingsScreen from './screens/BookingsScreen'
import ProfileScreen from './screens/ProfileScreen'

export type Screen = 'home' | 'search' | 'live' | 'bookings' | 'profile'

export default function App() {
  const [activeScreen, setActiveScreen] = useState<Screen>('home')
  const [darkMode, setDarkMode] = useState(false)

  const screens: Record<Screen, React.ReactNode> = {
    home: <HomeScreen darkMode={darkMode} />,
    search: <SearchScreen darkMode={darkMode} />,
    live: <LiveScreen darkMode={darkMode} />,
    bookings: <BookingsScreen darkMode={darkMode} />,
    profile: <ProfileScreen darkMode={darkMode} onToggleDark={() => setDarkMode(d => !d)} />,
  }

  return (
    <div className="min-h-screen flex items-center justify-center py-8 px-4"
      style={{ background: 'linear-gradient(135deg, #CBD5E1 0%, #E2E8F0 50%, #CBD5E1 100%)' }}>

      {/* Desktop label */}
      <div className="absolute top-6 left-1/2 -translate-x-1/2 text-center">
        <p className="text-sm text-slate-500 tracking-widest uppercase font-medium" style={{ fontFamily: 'Nunito, sans-serif' }}>
          Rail Sathi · Preview
        </p>
      </div>

      <PhoneFrame darkMode={darkMode}>
        <div className="relative flex flex-col h-full overflow-hidden"
          style={{ background: darkMode ? '#0F1115' : '#F6F7F9' }}>

          {/* Status bar */}
          <div className="flex items-center justify-between px-5 pt-3 pb-1 shrink-0"
            style={{ background: darkMode ? '#0F1115' : '#F6F7F9' }}>
            <span className="text-xs font-semibold" style={{
              fontFamily: 'Poppins, sans-serif',
              color: darkMode ? '#fff' : '#111'
            }}>9:41</span>
            <div className="flex items-center gap-1.5">
              <SignalIcon dark={darkMode} />
              <WifiIcon dark={darkMode} />
              <BatteryIcon dark={darkMode} />
            </div>
          </div>

          {/* Screen content */}
          <div className="flex-1 overflow-y-auto no-scrollbar">
            {screens[activeScreen]}
          </div>

          {/* Bottom navigation */}
          <BottomNav active={activeScreen} onChange={setActiveScreen} darkMode={darkMode} />
        </div>
      </PhoneFrame>
    </div>
  )
}

function SignalIcon({ dark }: { dark: boolean }) {
  const c = dark ? '#fff' : '#111'
  return (
    <svg width="16" height="12" viewBox="0 0 16 12" fill="none">
      <rect x="0" y="8" width="3" height="4" rx="0.5" fill={c} />
      <rect x="4.5" y="5" width="3" height="7" rx="0.5" fill={c} />
      <rect x="9" y="2" width="3" height="10" rx="0.5" fill={c} />
      <rect x="13.5" y="0" width="3" height="12" rx="0.5" fill={c} />
    </svg>
  )
}

function WifiIcon({ dark }: { dark: boolean }) {
  const c = dark ? '#fff' : '#111'
  return (
    <svg width="16" height="12" viewBox="0 0 16 12" fill="none">
      <path d="M8 10a1.5 1.5 0 1 1 0-3 1.5 1.5 0 0 1 0 3Z" fill={c} />
      <path d="M4.5 7.5A5 5 0 0 1 8 6a5 5 0 0 1 3.5 1.5" stroke={c} strokeWidth="1.5" strokeLinecap="round" />
      <path d="M1.5 5A8.5 8.5 0 0 1 8 3a8.5 8.5 0 0 1 6.5 2" stroke={c} strokeWidth="1.5" strokeLinecap="round" />
    </svg>
  )
}

function BatteryIcon({ dark }: { dark: boolean }) {
  const c = dark ? '#fff' : '#111'
  return (
    <svg width="24" height="12" viewBox="0 0 24 12" fill="none">
      <rect x="0.5" y="0.5" width="20" height="11" rx="2.5" stroke={c} strokeWidth="1" />
      <rect x="22" y="3.5" width="2" height="5" rx="1" fill={c} opacity="0.5" />
      <rect x="2" y="2" width="15" height="8" rx="1.5" fill={c} />
    </svg>
  )
}

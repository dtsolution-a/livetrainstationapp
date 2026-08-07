import { Home, Search, Radio, Ticket, User } from 'lucide-react'
import type { Screen } from '../App'

interface Props {
  active: Screen
  onChange: (s: Screen) => void
  darkMode: boolean
}

const tabs: { id: Screen; label: string; Icon: React.ElementType }[] = [
  { id: 'home', label: 'Home', Icon: Home },
  { id: 'search', label: 'Search', Icon: Search },
  { id: 'live', label: 'Live', Icon: Radio },
  { id: 'bookings', label: 'Bookings', Icon: Ticket },
  { id: 'profile', label: 'Profile', Icon: User },
]

export default function BottomNav({ active, onChange, darkMode }: Props) {
  const bg = darkMode ? '#171A1F' : '#FFFFFF'
  const border = darkMode ? '#1E2128' : '#E8E8E8'
  const inactiveColor = darkMode ? '#5A5A6A' : '#AAAAAA'

  return (
    <div className="shrink-0 flex items-center justify-around px-2 pb-safe"
      style={{
        background: bg,
        borderTop: `1px solid ${border}`,
        paddingTop: 10,
        paddingBottom: 20,
      }}>
      {tabs.map(({ id, label, Icon }) => {
        const isActive = active === id
        return (
          <button
            key={id}
            onClick={() => onChange(id)}
            className="flex flex-col items-center gap-0.5 min-w-[48px] min-h-[48px] justify-center"
            style={{ border: 'none', background: 'none', cursor: 'pointer' }}>
            <div className="relative flex items-center justify-center"
              style={{ width: 28, height: 28 }}>
              {isActive && (
                <div className="absolute inset-0 rounded-lg"
                  style={{ background: 'rgba(11,92,173,0.10)' }} />
              )}
              <Icon
                size={20}
                strokeWidth={isActive ? 2.5 : 1.8}
                color={isActive ? '#0B5CAD' : inactiveColor}
              />
            </div>
            <span style={{
              fontFamily: 'Nunito, sans-serif',
              fontSize: 10,
              fontWeight: isActive ? 600 : 400,
              color: isActive ? '#0B5CAD' : inactiveColor,
              letterSpacing: '0.01em',
            }}>
              {label}
            </span>
          </button>
        )
      })}
    </div>
  )
}

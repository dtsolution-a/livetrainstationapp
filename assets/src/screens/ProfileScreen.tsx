import {
  Moon, Sun, Bell, Heart, Shield, HelpCircle,
  Info, LogOut, ChevronRight, Train, MapPin, Clock
} from 'lucide-react'

interface Props {
  darkMode: boolean
  onToggleDark: () => void
}

const menuGroups = [
  {
    title: 'Travel',
    items: [
      { icon: Clock, label: 'Saved PNR', badge: '4' },
      { icon: Heart, label: 'Favorite Routes', badge: '6' },
    ],
  },
  {
    title: 'Preferences',
    items: [
      { icon: Bell, label: 'Notifications', badge: null },
    ],
  },
  {
    title: 'Support',
    items: [
      { icon: HelpCircle, label: 'Help & FAQ', badge: null },
      { icon: Shield, label: 'Privacy Policy', badge: null },
      { icon: Info, label: 'About Rail Sathi', badge: null },
    ],
  },
]

const stats = [
  { label: 'Journeys', value: '24', icon: Train },
  { label: 'Cities', value: '12', icon: MapPin },
  { label: 'Hours', value: '187', icon: Clock },
]

export default function ProfileScreen({ darkMode, onToggleDark }: Props) {
  const bg = darkMode ? '#0F1115' : '#F6F7F9'
  const card = darkMode ? '#171A1F' : '#FFFFFF'
  const ink = darkMode ? '#FFFFFF' : '#111111'
  const muted = darkMode ? '#A5A5A5' : '#666666'
  const divider = darkMode ? '#1E2128' : '#E8E8E8'

  return (
    <div style={{ background: bg, minHeight: '100%', paddingBottom: 16 }}>
      {/* Header */}
      <div className="px-6 pt-4 pb-5">
        <div className="flex items-center justify-between mb-5">
          <h1 style={{ fontFamily: 'Poppins', fontSize: 18, fontWeight: 700, color: ink, margin: 0 }}>
            Profile
          </h1>
          <button onClick={onToggleDark}
            className="flex items-center justify-center"
            style={{
              width: 40, height: 40, background: card, borderRadius: 12,
              border: `1px solid ${divider}`, cursor: 'pointer',
            }}>
            {darkMode
              ? <Sun size={18} color="#F9A825" strokeWidth={2} />
              : <Moon size={18} color={muted} strokeWidth={2} />
            }
          </button>
        </div>

        {/* Avatar + name */}
        <div className="flex items-center gap-4">
          <div className="relative">
            <div className="flex items-center justify-center rounded-full text-white font-bold"
              style={{
                width: 64, height: 64,
                background: 'linear-gradient(135deg, #0B5CAD, #1976D2)',
                fontFamily: 'Poppins', fontSize: 22,
              }}>
              AS
            </div>
            <div style={{
              position: 'absolute', bottom: 0, right: 0,
              width: 16, height: 16, borderRadius: '50%',
              background: '#2E7D32', border: `2px solid ${bg}`,
            }} />
          </div>
          <div>
            <h2 style={{ fontFamily: 'Poppins', fontSize: 17, fontWeight: 700, color: ink, margin: 0 }}>
              Arjun Sharma
            </h2>
            <p style={{ fontFamily: 'Nunito', fontSize: 12, color: muted, margin: '2px 0 0 0' }}>
              arjun.sharma@gmail.com
            </p>
            <p style={{ fontFamily: 'Nunito', fontSize: 11, color: '#0B5CAD', margin: '2px 0 0 0', fontWeight: 600 }}>
              Member since Jan 2023
            </p>
          </div>
        </div>
      </div>

      {/* Travel stats */}
      <div className="mx-6 mb-5 grid grid-cols-3 gap-2">
        {stats.map(s => (
          <div key={s.label} style={{
            background: card, borderRadius: 14, padding: '14px 10px',
            border: `1px solid ${divider}`, textAlign: 'center',
            boxShadow: '0 1px 4px rgba(0,0,0,0.05)',
          }}>
            <s.icon size={16} color="#0B5CAD" strokeWidth={1.8} style={{ marginBottom: 6 }} />
            <p style={{ fontFamily: 'Poppins', fontSize: 18, fontWeight: 700, color: ink, margin: 0 }}>
              {s.value}
            </p>
            <p style={{ fontFamily: 'Nunito', fontSize: 9, color: muted, margin: '2px 0 0 0', fontWeight: 600 }}>
              {s.label}
            </p>
          </div>
        ))}
      </div>

      {/* Menu groups */}
      {menuGroups.map(group => (
        <div key={group.title} className="px-6 mb-4">
          <p style={{ fontFamily: 'Nunito', fontSize: 10, fontWeight: 700, color: muted, textTransform: 'uppercase', letterSpacing: '0.08em', marginBottom: 8 }}>
            {group.title}
          </p>
          <div style={{ background: card, borderRadius: 16, border: `1px solid ${divider}`, overflow: 'hidden' }}>
            {group.items.map((item, i) => (
              <button key={item.label}
                style={{
                  width: '100%', display: 'flex', alignItems: 'center', gap: 12,
                  padding: '14px 16px', border: 'none', cursor: 'pointer',
                  background: 'transparent',
                  borderBottom: i < group.items.length - 1 ? `1px solid ${divider}` : 'none',
                }}>
                <div style={{
                  width: 36, height: 36, borderRadius: 10,
                  background: 'rgba(11,92,173,0.08)',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                }}>
                  <item.icon size={16} color="#0B5CAD" strokeWidth={2} />
                </div>
                <span style={{ flex: 1, fontFamily: 'Nunito', fontSize: 13, fontWeight: 600, color: ink, textAlign: 'left' }}>
                  {item.label}
                </span>
                {item.badge && (
                  <span style={{
                    fontFamily: 'Nunito', fontSize: 10, fontWeight: 700,
                    background: '#0B5CAD', color: '#fff',
                    padding: '2px 8px', borderRadius: 10, marginRight: 4,
                  }}>
                    {item.badge}
                  </span>
                )}
                <ChevronRight size={16} color={muted} strokeWidth={1.8} />
              </button>
            ))}
          </div>
        </div>
      ))}

      {/* Logout */}
      <div className="px-6">
        <button style={{
          width: '100%', height: 48, borderRadius: 13,
          border: `1.5px solid rgba(211,47,47,0.3)`, cursor: 'pointer',
          background: 'rgba(211,47,47,0.06)',
          display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8,
        }}>
          <LogOut size={16} color="#D32F2F" strokeWidth={2} />
          <span style={{ fontFamily: 'Poppins', fontSize: 14, fontWeight: 600, color: '#D32F2F' }}>
            Sign Out
          </span>
        </button>
      </div>
    </div>
  )
}

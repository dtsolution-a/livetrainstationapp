import { useState } from 'react'
import {
  Bell, ChevronRight, Search, Clock,
  CreditCard, Activity, Train, History, Radio, Calendar, DollarSign, Zap
} from 'lucide-react'

interface Props {
  darkMode: boolean
}

const quickCards = [
  { icon: CreditCard, label: 'PNR Status', desc: 'Check booking status', color: '#0B5CAD' },
  { icon: Train, label: 'Train Info', desc: 'Schedule & details', color: '#111' },
  { icon: Activity, label: 'Live Tracking', desc: 'Real-time location', color: '#2E7D32' },
  { icon: History, label: 'Train History', desc: 'Past journey data', color: '#111' },
  { icon: Radio, label: 'Live at Station', desc: 'Trains at platform', color: '#111' },
  { icon: Search, label: 'Train Search', desc: 'Find trains', color: '#111' },
  { icon: Calendar, label: 'Seat Availability', desc: 'Check seats', color: '#111' },
  { icon: DollarSign, label: 'Fare Lookup', desc: 'Fare & charges', color: '#111' },
]

const recentSearches = [
  { type: 'PNR', value: '2456781234', label: 'PNR Status' },
  { type: 'Train', value: '12951', label: 'Mumbai Rajdhani' },
  { type: 'Route', value: 'NDLS → MMCT', label: 'Popular route' },
]

const popularRoutes = [
  { from: 'Delhi', fromCode: 'NDLS', to: 'Mumbai', toCode: 'MMCT', duration: '15h 35m', trains: 12 },
  { from: 'Ahmedabad', fromCode: 'ADI', to: 'Jaipur', toCode: 'JP', duration: '7h 20m', trains: 6 },
  { from: 'Chennai', fromCode: 'MAS', to: 'Bengaluru', toCode: 'SBC', duration: '5h 45m', trains: 18 },
  { from: 'Kolkata', fromCode: 'HWH', to: 'Delhi', toCode: 'NDLS', duration: '17h 10m', trains: 9 },
]

export default function HomeScreen({ darkMode }: Props) {
  const [searchFocus, setSearchFocus] = useState(false)
  const [selectedCard, setSelectedCard] = useState<string | null>(null)

  const bg = darkMode ? '#0F1115' : '#F6F7F9'
  const card = darkMode ? '#171A1F' : '#FFFFFF'
  const ink = darkMode ? '#FFFFFF' : '#111111'
  const muted = darkMode ? '#A5A5A5' : '#666666'
  const divider = darkMode ? '#1E2128' : '#E8E8E8'

  return (
    <div className="pb-4" style={{ background: bg }}>
      {/* Header */}
      <div className="px-6 pt-4 pb-3">
        <div className="flex items-center justify-between mb-4">
          <div>
            <p style={{ fontFamily: 'Nunito', fontSize: 13, color: muted, fontWeight: 500 }}>
              Good Morning 👋
            </p>
            <h1 style={{ fontFamily: 'Poppins', fontSize: 20, fontWeight: 700, color: ink, margin: 0, lineHeight: 1.2 }}>
              Arjun Sharma
            </h1>
          </div>
          <div className="flex items-center gap-3">
            <button className="relative flex items-center justify-center"
              style={{ width: 40, height: 40, background: card, borderRadius: 12, border: `1px solid ${divider}` }}>
              <Bell size={18} color={muted} strokeWidth={1.8} />
              <span className="absolute top-2 right-2 w-1.5 h-1.5 rounded-full bg-red-500" />
            </button>
            <div className="flex items-center justify-center rounded-full font-bold text-white text-sm"
              style={{ width: 40, height: 40, background: '#0B5CAD', fontFamily: 'Poppins', fontSize: 15 }}>
              AS
            </div>
          </div>
        </div>

        {/* Search bar */}
        <div className="flex items-center gap-3 px-4"
          style={{
            height: 48,
            background: card,
            borderRadius: 14,
            border: `1.5px solid ${searchFocus ? '#0B5CAD' : divider}`,
            transition: 'border-color 0.2s',
            boxShadow: searchFocus ? '0 0 0 3px rgba(11,92,173,0.10)' : 'none',
          }}>
          <Search size={16} color="#0B5CAD" strokeWidth={2} />
          <input
            placeholder="Search Train Number, Station or PNR"
            onFocus={() => setSearchFocus(true)}
            onBlur={() => setSearchFocus(false)}
            style={{
              flex: 1,
              border: 'none',
              outline: 'none',
              background: 'transparent',
              fontFamily: 'Nunito',
              fontSize: 13,
              color: ink,
            }}
          />
        </div>
      </div>

      {/* Service Banner */}
      <div className="mx-6 mb-5 overflow-hidden"
        style={{
          background: darkMode ? '#0D1B35' : 'linear-gradient(135deg, #0B5CAD 0%, #1976D2 100%)',
          borderRadius: 18,
          padding: '16px 20px',
          position: 'relative',
        }}>
        <div style={{ position: 'relative', zIndex: 1 }}>
          <p style={{ fontFamily: 'Nunito', fontSize: 11, color: 'rgba(255,255,255,0.75)', fontWeight: 600, letterSpacing: '0.08em', textTransform: 'uppercase', marginBottom: 4 }}>
            Indian Railways
          </p>
          <h3 style={{ fontFamily: 'Poppins', fontSize: 16, fontWeight: 700, color: '#fff', margin: '0 0 2px 0' }}>
            Your Smart Railway
          </h3>
          <p style={{ fontFamily: 'Poppins', fontSize: 16, fontWeight: 600, color: 'rgba(255,255,255,0.85)', margin: 0 }}>
            Companion
          </p>
          <p style={{ fontFamily: 'Nunito', fontSize: 11, color: 'rgba(255,255,255,0.65)', marginTop: 8 }}>
            Real-time tracking · PNR · Fare info
          </p>
        </div>
        {/* Decorative train silhouette */}
        <div style={{ position: 'absolute', right: 16, top: '50%', transform: 'translateY(-50%)', opacity: 0.18 }}>
          <TrainIllustration />
        </div>
      </div>

      {/* Quick Access */}
      <div className="px-6 mb-5">
        <h2 style={{ fontFamily: 'Poppins', fontSize: 14, fontWeight: 600, color: ink, marginBottom: 12 }}>
          Quick Access
        </h2>
        <div className="grid grid-cols-4 gap-2">
          {quickCards.map((c) => {
            const isSelected = selectedCard === c.label
            return (
              <button
                key={c.label}
                onClick={() => setSelectedCard(isSelected ? null : c.label)}
                style={{
                  background: isSelected ? '#0B5CAD' : card,
                  borderRadius: 14,
                  padding: '12px 6px',
                  border: `1px solid ${isSelected ? '#0B5CAD' : divider}`,
                  cursor: 'pointer',
                  transition: 'all 0.18s ease',
                  boxShadow: isSelected ? '0 4px 12px rgba(11,92,173,0.28)' : '0 1px 3px rgba(0,0,0,0.06)',
                }}>
                <c.icon size={20} color={isSelected ? '#fff' : '#0B5CAD'} strokeWidth={1.8} style={{ marginBottom: 6 }} />
                <p style={{
                  fontFamily: 'Nunito',
                  fontSize: 9.5,
                  fontWeight: 600,
                  color: isSelected ? '#fff' : ink,
                  margin: 0,
                  lineHeight: 1.3,
                  textAlign: 'center',
                }}>
                  {c.label}
                </p>
              </button>
            )
          })}
        </div>
      </div>

      {/* Recent Searches */}
      <div className="px-6 mb-5">
        <div className="flex items-center justify-between mb-3">
          <h2 style={{ fontFamily: 'Poppins', fontSize: 14, fontWeight: 600, color: ink }}>
            Recent Searches
          </h2>
          <button style={{ fontFamily: 'Nunito', fontSize: 12, color: '#0B5CAD', fontWeight: 600, background: 'none', border: 'none', cursor: 'pointer' }}>
            Clear all
          </button>
        </div>
        <div className="flex gap-2 overflow-x-auto no-scrollbar pb-1">
          {recentSearches.map((r) => (
            <div key={r.value}
              style={{
                background: card,
                borderRadius: 12,
                padding: '10px 14px',
                border: `1px solid ${divider}`,
                flexShrink: 0,
                minWidth: 130,
              }}>
              <div className="flex items-center gap-2 mb-1">
                <Clock size={11} color="#0B5CAD" strokeWidth={2} />
                <span style={{ fontFamily: 'Nunito', fontSize: 9, fontWeight: 600, color: '#0B5CAD', textTransform: 'uppercase', letterSpacing: '0.06em' }}>
                  {r.type}
                </span>
              </div>
              <p style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 600, color: ink, margin: 0 }}>
                {r.value}
              </p>
              <p style={{ fontFamily: 'Nunito', fontSize: 10, color: muted, margin: '2px 0 0 0' }}>
                {r.label}
              </p>
            </div>
          ))}
        </div>
      </div>

      {/* Popular Routes */}
      <div className="px-6">
        <div className="flex items-center justify-between mb-3">
          <h2 style={{ fontFamily: 'Poppins', fontSize: 14, fontWeight: 600, color: ink }}>
            Popular Routes
          </h2>
          <button style={{ fontFamily: 'Nunito', fontSize: 12, color: '#0B5CAD', fontWeight: 600, background: 'none', border: 'none', cursor: 'pointer' }}>
            See all
          </button>
        </div>
        <div className="flex flex-col gap-2">
          {popularRoutes.map((r) => (
            <div key={r.from + r.to}
              style={{
                background: card,
                borderRadius: 14,
                padding: '14px 16px',
                border: `1px solid ${divider}`,
                boxShadow: '0 1px 4px rgba(0,0,0,0.05)',
              }}>
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-3 flex-1">
                  <div className="text-center">
                    <p style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 700, color: ink, margin: 0 }}>
                      {r.from}
                    </p>
                    <p style={{ fontFamily: 'Nunito', fontSize: 9, color: '#0B5CAD', fontWeight: 600, margin: 0 }}>
                      {r.fromCode}
                    </p>
                  </div>
                  <div className="flex-1 flex flex-col items-center gap-1">
                    <div className="flex items-center gap-1 w-full">
                      <div style={{ flex: 1, height: 1, background: divider }} />
                      <Zap size={10} color="#0B5CAD" strokeWidth={2} />
                      <div style={{ flex: 1, height: 1, background: divider }} />
                    </div>
                    <span style={{ fontFamily: 'Nunito', fontSize: 9, color: muted, fontWeight: 500 }}>
                      {r.duration}
                    </span>
                  </div>
                  <div className="text-center">
                    <p style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 700, color: ink, margin: 0 }}>
                      {r.to}
                    </p>
                    <p style={{ fontFamily: 'Nunito', fontSize: 9, color: '#0B5CAD', fontWeight: 600, margin: 0 }}>
                      {r.toCode}
                    </p>
                  </div>
                </div>
                <div className="flex items-center gap-2 ml-4">
                  <div className="text-right">
                    <p style={{ fontFamily: 'Nunito', fontSize: 10, color: muted, margin: 0 }}>Trains</p>
                    <p style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 700, color: ink, margin: 0 }}>
                      {r.trains}
                    </p>
                  </div>
                  <ChevronRight size={16} color={muted} strokeWidth={1.8} />
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  )
}

function TrainIllustration() {
  return (
    <svg width="100" height="60" viewBox="0 0 100 60" fill="none">
      <rect x="5" y="20" width="70" height="28" rx="8" fill="white" />
      <rect x="15" y="24" width="12" height="10" rx="2" fill="white" opacity="0.5" />
      <rect x="32" y="24" width="12" height="10" rx="2" fill="white" opacity="0.5" />
      <rect x="49" y="24" width="12" height="10" rx="2" fill="white" opacity="0.5" />
      <rect x="5" y="20" width="70" height="6" rx="3" fill="white" opacity="0.3" />
      <circle cx="22" cy="50" r="6" fill="white" opacity="0.9" />
      <circle cx="22" cy="50" r="3" fill="rgba(255,255,255,0.4)" />
      <circle cx="58" cy="50" r="6" fill="white" opacity="0.9" />
      <circle cx="58" cy="50" r="3" fill="rgba(255,255,255,0.4)" />
      <rect x="75" y="22" width="18" height="18" rx="6" fill="white" opacity="0.7" />
      <rect x="0" y="46" width="100" height="2" rx="1" fill="white" opacity="0.3" />
    </svg>
  )
}

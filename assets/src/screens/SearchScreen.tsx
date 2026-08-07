import { useState } from 'react'
import { Search, MapPin, Calendar, ChevronDown, ArrowRight, Filter } from 'lucide-react'

interface Props { darkMode: boolean }

const trainResults = [
  {
    number: '12951',
    name: 'Mumbai Rajdhani',
    from: 'NDLS', fromCity: 'New Delhi',
    to: 'MMCT', toCity: 'Mumbai Central',
    depart: '16:25', arrive: '08:15',
    duration: '15h 50m',
    days: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    runDays: [1, 1, 1, 1, 1, 0, 1],
    classes: ['1A', '2A', '3A'],
    avail: { '1A': 'AVL 12', '2A': 'AVL 28', '3A': 'WL 4' },
  },
  {
    number: '12953',
    name: 'August Kranti Rajdhani',
    from: 'NDLS', fromCity: 'New Delhi',
    to: 'MMCT', toCity: 'Mumbai Central',
    depart: '17:40', arrive: '10:55',
    duration: '17h 15m',
    days: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    runDays: [0, 1, 0, 1, 0, 1, 0],
    classes: ['1A', '2A', '3A', 'SL'],
    avail: { '1A': 'AVL 4', '2A': 'RAC 3', '3A': 'AVL 44', 'SL': 'AVL 120' },
  },
  {
    number: '12909',
    name: 'Garib Rath Express',
    from: 'NDLS', fromCity: 'New Delhi',
    to: 'BDTS', toCity: 'Bandra Terminus',
    depart: '15:35', arrive: '12:20',
    duration: '20h 45m',
    days: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    runDays: [1, 0, 1, 0, 1, 0, 0],
    classes: ['3A', 'CC'],
    avail: { '3A': 'AVL 88', 'CC': 'AVL 20' },
  },
]

const classBadgeColor: Record<string, { bg: string; text: string }> = {
  '1A': { bg: '#FFF8E1', text: '#E65100' },
  '2A': { bg: '#E3F2FD', text: '#0B5CAD' },
  '3A': { bg: '#E8F5E9', text: '#2E7D32' },
  'SL': { bg: '#F3E5F5', text: '#7B1FA2' },
  'CC': { bg: '#FBE9E7', text: '#BF360C' },
}

const availColor = (s: string) => {
  if (s.startsWith('AVL')) return '#2E7D32'
  if (s.startsWith('RAC')) return '#F9A825'
  return '#D32F2F'
}

export default function SearchScreen({ darkMode }: Props) {
  const [from, setFrom] = useState('New Delhi')
  const [to, setTo] = useState('Mumbai Central')
  const [date] = useState('Thu, 17 Jul 2025')
  const [cls] = useState('All Classes')
  const [searched, setSearched] = useState(true)
  const [expandedTrain, setExpandedTrain] = useState<string | null>(null)

  const bg = darkMode ? '#0F1115' : '#F6F7F9'
  const card = darkMode ? '#171A1F' : '#FFFFFF'
  const ink = darkMode ? '#FFFFFF' : '#111111'
  const muted = darkMode ? '#A5A5A5' : '#666666'
  const divider = darkMode ? '#1E2128' : '#E8E8E8'

  return (
    <div style={{ background: bg, minHeight: '100%' }}>
      {/* Header */}
      <div className="px-6 pt-4 pb-4" style={{ background: card, borderBottom: `1px solid ${divider}` }}>
        <h1 style={{ fontFamily: 'Poppins', fontSize: 18, fontWeight: 700, color: ink, margin: '0 0 14px 0' }}>
          Train Search
        </h1>

        {/* From / To */}
        <div style={{ background: bg, borderRadius: 14, overflow: 'hidden', marginBottom: 10 }}>
          <div className="flex items-center gap-3 px-4" style={{ height: 46, borderBottom: `1px solid ${divider}` }}>
            <MapPin size={14} color="#0B5CAD" strokeWidth={2} />
            <input value={from} onChange={e => setFrom(e.target.value)}
              style={{ flex: 1, border: 'none', outline: 'none', background: 'transparent', fontFamily: 'Nunito', fontSize: 13, fontWeight: 600, color: ink }} />
            <span style={{ fontFamily: 'Nunito', fontSize: 10, color: '#0B5CAD', fontWeight: 700 }}>NDLS</span>
          </div>
          <div className="flex items-center gap-3 px-4" style={{ height: 46 }}>
            <MapPin size={14} color={muted} strokeWidth={2} />
            <input value={to} onChange={e => setTo(e.target.value)}
              style={{ flex: 1, border: 'none', outline: 'none', background: 'transparent', fontFamily: 'Nunito', fontSize: 13, fontWeight: 600, color: ink }} />
            <span style={{ fontFamily: 'Nunito', fontSize: 10, color: muted, fontWeight: 700 }}>MMCT</span>
          </div>
        </div>

        {/* Date + Class row */}
        <div className="flex gap-2 mb-3">
          <div className="flex items-center gap-2 px-3 flex-1" style={{ height: 40, background: bg, borderRadius: 10, border: `1px solid ${divider}` }}>
            <Calendar size={13} color="#0B5CAD" strokeWidth={2} />
            <span style={{ fontFamily: 'Nunito', fontSize: 11, color: ink, fontWeight: 600 }}>{date}</span>
          </div>
          <div className="flex items-center gap-1 px-3" style={{ height: 40, background: bg, borderRadius: 10, border: `1px solid ${divider}` }}>
            <span style={{ fontFamily: 'Nunito', fontSize: 11, color: muted, fontWeight: 500 }}>{cls}</span>
            <ChevronDown size={12} color={muted} strokeWidth={2} />
          </div>
        </div>

        <button
          onClick={() => setSearched(true)}
          style={{
            width: '100%', height: 46, background: '#0B5CAD', borderRadius: 12,
            border: 'none', cursor: 'pointer', fontFamily: 'Poppins', fontSize: 14,
            fontWeight: 600, color: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8,
          }}>
          <Search size={16} color="#fff" strokeWidth={2} />
          Search Trains
        </button>
      </div>

      {/* Results */}
      {searched && (
        <div className="px-4 pt-4">
          <div className="flex items-center justify-between mb-3">
            <p style={{ fontFamily: 'Nunito', fontSize: 12, color: muted, fontWeight: 500 }}>
              <span style={{ color: ink, fontWeight: 700 }}>{trainResults.length} trains</span> found · Thu 17 Jul
            </p>
            <button className="flex items-center gap-1.5 px-3"
              style={{ height: 32, background: card, borderRadius: 8, border: `1px solid ${divider}`, cursor: 'pointer' }}>
              <Filter size={12} color={muted} strokeWidth={2} />
              <span style={{ fontFamily: 'Nunito', fontSize: 11, color: muted, fontWeight: 600 }}>Filter</span>
            </button>
          </div>

          <div className="flex flex-col gap-3 pb-4">
            {trainResults.map((t) => {
              const expanded = expandedTrain === t.number
              return (
                <div key={t.number}
                  style={{ background: card, borderRadius: 16, border: `1px solid ${divider}`, overflow: 'hidden', boxShadow: '0 2px 8px rgba(0,0,0,0.06)' }}>
                  <div className="p-4">
                    {/* Train header */}
                    <div className="flex items-start justify-between mb-3">
                      <div>
                        <div className="flex items-center gap-2 mb-0.5">
                          <span style={{ fontFamily: 'Nunito', fontSize: 10, color: '#0B5CAD', fontWeight: 700, background: 'rgba(11,92,173,0.08)', padding: '2px 6px', borderRadius: 4 }}>
                            {t.number}
                          </span>
                        </div>
                        <p style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 700, color: ink, margin: 0 }}>
                          {t.name}
                        </p>
                      </div>
                      <div className="text-right">
                        <p style={{ fontFamily: 'Nunito', fontSize: 10, color: muted, margin: 0 }}>Duration</p>
                        <p style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 700, color: ink, margin: 0 }}>
                          {t.duration}
                        </p>
                      </div>
                    </div>

                    {/* Time row */}
                    <div className="flex items-center gap-3 mb-3">
                      <div>
                        <p style={{ fontFamily: 'Poppins', fontSize: 18, fontWeight: 700, color: ink, margin: 0, lineHeight: 1 }}>
                          {t.depart}
                        </p>
                        <p style={{ fontFamily: 'Nunito', fontSize: 9, color: muted, margin: '2px 0 0 0' }}>{t.fromCity}</p>
                      </div>
                      <div className="flex-1 flex flex-col items-center">
                        <div className="w-full flex items-center gap-1">
                          <div style={{ flex: 1, height: 1, background: divider }} />
                          <ArrowRight size={12} color="#0B5CAD" strokeWidth={2} />
                          <div style={{ flex: 1, height: 1, background: divider }} />
                        </div>
                        <div className="flex gap-1 mt-1">
                          {t.days.map((d, i) => (
                            <span key={i} style={{
                              fontFamily: 'Nunito', fontSize: 7, fontWeight: 700,
                              color: t.runDays[i] ? '#2E7D32' : muted,
                              opacity: t.runDays[i] ? 1 : 0.4,
                            }}>{d}</span>
                          ))}
                        </div>
                      </div>
                      <div className="text-right">
                        <p style={{ fontFamily: 'Poppins', fontSize: 18, fontWeight: 700, color: ink, margin: 0, lineHeight: 1 }}>
                          {t.arrive}
                        </p>
                        <p style={{ fontFamily: 'Nunito', fontSize: 9, color: muted, margin: '2px 0 0 0' }}>{t.toCity}</p>
                      </div>
                    </div>

                    {/* Classes */}
                    <div className="flex items-center gap-2 flex-wrap">
                      {t.classes.map(c => {
                        const col = classBadgeColor[c] ?? { bg: '#f0f0f0', text: '#666' }
                        return (
                          <span key={c} style={{
                            fontFamily: 'Nunito', fontSize: 9, fontWeight: 700,
                            padding: '3px 8px', borderRadius: 6,
                            background: col.bg, color: col.text,
                          }}>{c}</span>
                        )
                      })}
                    </div>
                  </div>

                  {/* Expand: availability */}
                  <button
                    onClick={() => setExpandedTrain(expanded ? null : t.number)}
                    style={{
                      width: '100%', padding: '10px 16px',
                      background: 'rgba(11,92,173,0.04)',
                      borderTop: `1px solid ${divider}`,
                      border: 'none', cursor: 'pointer',
                      display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 4,
                    }}>
                    <span style={{ fontFamily: 'Nunito', fontSize: 11, fontWeight: 700, color: '#0B5CAD' }}>
                      {expanded ? 'Hide' : 'View'} Availability
                    </span>
                    <ChevronDown size={12} color="#0B5CAD" strokeWidth={2}
                      style={{ transform: expanded ? 'rotate(180deg)' : 'none', transition: 'transform 0.2s' }} />
                  </button>

                  {expanded && (
                    <div className="px-4 py-3" style={{ borderTop: `1px solid ${divider}` }}>
                      <div className="flex flex-col gap-2">
                        {Object.entries(t.avail).map(([cls, status]) => (
                          <div key={cls} className="flex items-center justify-between">
                            <span style={{ fontFamily: 'Nunito', fontSize: 12, fontWeight: 600, color: ink }}>{cls}</span>
                            <div className="flex items-center gap-2">
                              <span style={{ fontFamily: 'Nunito', fontSize: 12, fontWeight: 700, color: availColor(status) }}>
                                {status}
                              </span>
                              <button style={{
                                padding: '4px 12px', borderRadius: 6,
                                background: '#0B5CAD', border: 'none', cursor: 'pointer',
                                fontFamily: 'Nunito', fontSize: 10, fontWeight: 700, color: '#fff',
                              }}>Book</button>
                            </div>
                          </div>
                        ))}
                      </div>
                    </div>
                  )}
                </div>
              )
            })}
          </div>
        </div>
      )}
    </div>
  )
}

import { useState, useEffect } from 'react'
import { ChevronDown } from 'lucide-react'

interface Props { darkMode: boolean }

const stations = [
  { name: 'New Delhi', code: 'NDLS', sched: '16:25', actual: '16:25', status: 'departed', delay: 0 },
  { name: 'Mathura Jn', code: 'MTJ', sched: '18:05', actual: '18:11', status: 'departed', delay: 6 },
  { name: 'Bharatpur', code: 'BTE', sched: '18:40', actual: '18:44', status: 'departed', delay: 4 },
  { name: 'Sawai Madhopur', code: 'SWM', sched: '19:55', actual: '20:03', status: 'departed', delay: 8 },
  { name: 'Kota Jn', code: 'KOTA', sched: '21:10', actual: '21:22', status: 'current', delay: 12 },
  { name: 'Ratlam Jn', code: 'RTM', sched: '23:15', actual: '23:27+', status: 'upcoming', delay: null },
  { name: 'Vadodara Jn', code: 'BRC', sched: '01:38', actual: '01:50+', status: 'upcoming', delay: null },
  { name: 'Surat', code: 'ST', sched: '03:25', actual: '03:37+', status: 'upcoming', delay: null },
  { name: 'Borivali', code: 'BVI', sched: '06:30', actual: '06:42+', status: 'upcoming', delay: null },
  { name: 'Mumbai Central', code: 'MMCT', sched: '08:15', actual: '08:27+', status: 'upcoming', delay: null },
]

export default function LiveScreen({ darkMode }: Props) {
  const [speed, setSpeed] = useState(87)
  const [expanded, setExpanded] = useState(false)

  useEffect(() => {
    const t = setInterval(() => {
      setSpeed(s => Math.max(60, Math.min(130, s + (Math.random() > 0.5 ? 3 : -3))))
    }, 2000)
    return () => clearInterval(t)
  }, [])

  const bg = darkMode ? '#0F1115' : '#F6F7F9'
  const card = darkMode ? '#171A1F' : '#FFFFFF'
  const ink = darkMode ? '#FFFFFF' : '#111111'
  const muted = darkMode ? '#A5A5A5' : '#666666'
  const divider = darkMode ? '#1E2128' : '#E8E8E8'

  const progressPct = Math.round(((stations.filter(s => s.status === 'departed').length) / stations.length) * 100)

  return (
    <div style={{ background: bg, minHeight: '100%' }}>
      {/* Header */}
      <div className="px-6 pt-4 pb-4">
        <p style={{ fontFamily: 'Nunito', fontSize: 12, color: muted, fontWeight: 500, marginBottom: 2 }}>
          Live Tracking
        </p>
        <h1 style={{ fontFamily: 'Poppins', fontSize: 18, fontWeight: 700, color: ink, margin: 0 }}>
          12951 · Mumbai Rajdhani
        </h1>
      </div>

      {/* Live map placeholder */}
      <div className="mx-6 mb-4 relative overflow-hidden"
        style={{ height: 150, borderRadius: 16, background: darkMode ? '#0D1B35' : '#E8F0FB' }}>
        {/* Grid lines */}
        <svg width="100%" height="100%" style={{ position: 'absolute', inset: 0 }}>
          {[0, 25, 50, 75, 100].map(y => (
            <line key={y} x1="0" y1={`${y}%`} x2="100%" y2={`${y}%`}
              stroke={darkMode ? 'rgba(255,255,255,0.04)' : 'rgba(11,92,173,0.08)'} strokeWidth="1" />
          ))}
          {[0, 20, 40, 60, 80, 100].map(x => (
            <line key={x} x1={`${x}%`} y1="0" x2={`${x}%`} y2="100%"
              stroke={darkMode ? 'rgba(255,255,255,0.04)' : 'rgba(11,92,173,0.08)'} strokeWidth="1" />
          ))}
          {/* Route line */}
          <path d="M 20,120 Q 100,80 200,90 Q 260,95 320,60"
            stroke="#0B5CAD" strokeWidth="2.5" fill="none" strokeDasharray="6 3" opacity="0.7" />
          {/* Train dot */}
          <circle cx="200" cy="90" r="6" fill="#0B5CAD" />
          <circle cx="200" cy="90" r="10" fill="#0B5CAD" opacity="0.2" />
        </svg>
        <div style={{ position: 'absolute', top: 10, left: 14 }}>
          <span style={{
            fontFamily: 'Nunito', fontSize: 9, fontWeight: 700,
            background: '#0B5CAD', color: '#fff', padding: '3px 8px', borderRadius: 4,
            textTransform: 'uppercase', letterSpacing: '0.06em',
          }}>● LIVE</span>
        </div>
        <div style={{ position: 'absolute', bottom: 10, right: 14, textAlign: 'right' }}>
          <p style={{ fontFamily: 'Poppins', fontSize: 10, color: darkMode ? '#A5A5A5' : '#666', margin: 0 }}>
            Near Kota Jn
          </p>
        </div>
      </div>

      {/* Stats row */}
      <div className="mx-6 grid grid-cols-4 gap-2 mb-4">
        {[
          { label: 'Speed', value: `${Math.round(speed)}`, unit: 'km/h', accent: true },
          { label: 'Delay', value: '12', unit: 'min', accent: false },
          { label: 'Platform', value: '4', unit: '', accent: false },
          { label: 'Distance', value: '682', unit: 'km', accent: false },
        ].map(s => (
          <div key={s.label} style={{
            background: s.accent ? '#0B5CAD' : card,
            borderRadius: 12,
            padding: '10px 8px',
            border: `1px solid ${s.accent ? '#0B5CAD' : divider}`,
            textAlign: 'center',
          }}>
            <p style={{ fontFamily: 'Poppins', fontSize: 14, fontWeight: 700, color: s.accent ? '#fff' : ink, margin: 0, lineHeight: 1 }}>
              {s.value}
            </p>
            <p style={{ fontFamily: 'Nunito', fontSize: 8, color: s.accent ? 'rgba(255,255,255,0.75)' : muted, margin: '3px 0 0 0', fontWeight: 600 }}>
              {s.label}{s.unit ? ` · ${s.unit}` : ''}
            </p>
          </div>
        ))}
      </div>

      {/* Journey progress */}
      <div className="mx-6 mb-4 p-4" style={{ background: card, borderRadius: 16, border: `1px solid ${divider}` }}>
        <div className="flex items-center justify-between mb-2">
          <span style={{ fontFamily: 'Nunito', fontSize: 11, color: muted, fontWeight: 600 }}>Journey Progress</span>
          <span style={{ fontFamily: 'Poppins', fontSize: 12, fontWeight: 700, color: '#0B5CAD' }}>{progressPct}%</span>
        </div>
        <div style={{ height: 6, background: divider, borderRadius: 4, overflow: 'hidden' }}>
          <div style={{
            height: '100%',
            width: `${progressPct}%`,
            background: 'linear-gradient(90deg, #0B5CAD, #1976D2)',
            borderRadius: 4,
            transition: 'width 0.5s ease',
          }} />
        </div>
        <div className="flex justify-between mt-2">
          <span style={{ fontFamily: 'Nunito', fontSize: 9, color: muted }}>NDLS</span>
          <span style={{ fontFamily: 'Nunito', fontSize: 9, color: muted }}>MMCT</span>
        </div>
      </div>

      {/* Timeline */}
      <div className="mx-6 mb-4 p-4" style={{ background: card, borderRadius: 16, border: `1px solid ${divider}` }}>
        <div className="flex items-center justify-between mb-3">
          <h3 style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 700, color: ink, margin: 0 }}>
            Station Timeline
          </h3>
          <button onClick={() => setExpanded(e => !e)}
            className="flex items-center gap-1"
            style={{ background: 'none', border: 'none', cursor: 'pointer' }}>
            <span style={{ fontFamily: 'Nunito', fontSize: 11, color: '#0B5CAD', fontWeight: 600 }}>
              {expanded ? 'Show less' : 'Show all'}
            </span>
            <ChevronDown size={12} color="#0B5CAD"
              style={{ transform: expanded ? 'rotate(180deg)' : 'none', transition: 'transform 0.2s' }} />
          </button>
        </div>

        <div className="flex flex-col">
          {(expanded ? stations : stations.slice(3, 8)).map((s, i, arr) => {
            const isDeparted = s.status === 'departed'
            const isCurrent = s.status === 'current'
            const dotColor = isDeparted ? '#2E7D32' : isCurrent ? '#0B5CAD' : divider
            const dotBorder = isCurrent ? '#0B5CAD' : isDeparted ? '#2E7D32' : darkMode ? '#333' : '#ccc'

            return (
              <div key={s.code} className="flex gap-3">
                {/* Timeline track */}
                <div className="flex flex-col items-center" style={{ width: 16, flexShrink: 0 }}>
                  <div style={{
                    width: 12, height: 12, borderRadius: '50%',
                    background: dotColor, border: `2px solid ${dotBorder}`,
                    marginTop: 2, flexShrink: 0,
                    boxShadow: isCurrent ? '0 0 0 3px rgba(11,92,173,0.2)' : 'none',
                  }} />
                  {i < arr.length - 1 && (
                    <div style={{
                      width: 2, flex: 1, minHeight: 20,
                      background: isDeparted ? '#2E7D32' : divider,
                      opacity: isDeparted ? 0.5 : 0.4,
                    }} />
                  )}
                </div>
                {/* Station info */}
                <div style={{ paddingBottom: i < arr.length - 1 ? 12 : 0, flex: 1 }}>
                  <div className="flex items-center justify-between">
                    <div>
                      <p style={{
                        fontFamily: 'Nunito', fontSize: 12, fontWeight: isCurrent ? 700 : 600,
                        color: isCurrent ? '#0B5CAD' : ink, margin: 0,
                      }}>
                        {s.name}
                        {isCurrent && <span style={{ fontSize: 9, fontWeight: 700, color: '#0B5CAD', marginLeft: 6, background: 'rgba(11,92,173,0.1)', padding: '1px 5px', borderRadius: 4 }}>● HERE</span>}
                      </p>
                      <p style={{ fontFamily: 'Nunito', fontSize: 9, color: muted, margin: 0 }}>{s.code}</p>
                    </div>
                    <div className="text-right">
                      <p style={{ fontFamily: 'Poppins', fontSize: 11, fontWeight: 700, color: ink, margin: 0 }}>
                        {s.actual}
                      </p>
                      {s.delay !== null && s.delay > 0 && (
                        <p style={{ fontFamily: 'Nunito', fontSize: 9, color: '#F9A825', margin: 0, fontWeight: 600 }}>
                          +{s.delay} min
                        </p>
                      )}
                      {s.delay === 0 && (
                        <p style={{ fontFamily: 'Nunito', fontSize: 9, color: '#2E7D32', margin: 0, fontWeight: 600 }}>
                          On time
                        </p>
                      )}
                    </div>
                  </div>
                </div>
              </div>
            )
          })}
        </div>
      </div>
    </div>
  )
}

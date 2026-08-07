import { useState } from 'react'
import { CreditCard, ChevronRight } from 'lucide-react'

interface Props { darkMode: boolean }

const tabs = ['PNR Status', 'Seat Availability', 'Fare Lookup']

const pnrData = {
  pnr: '2456781234',
  train: '12951 · Mumbai Rajdhani',
  date: 'Thu, 17 Jul 2025',
  depart: 'New Delhi (NDLS) · 16:25',
  arrive: 'Mumbai Central (MMCT) · 08:15',
  passengers: [
    { name: 'Arjun Sharma', age: 28, coach: 'B1', berth: '24 (LB)', status: 'CNF', statusType: 'confirmed' },
    { name: 'Priya Sharma', age: 25, coach: 'B1', berth: '25 (MB)', status: 'CNF', statusType: 'confirmed' },
    { name: 'Rakesh Kumar', age: 55, coach: 'B1', berth: 'RAC 12', status: 'RAC', statusType: 'rac' },
  ],
  chartPrepared: true,
}

const availData = [
  { cls: '1A', dates: [
    { d: '17', avail: 'confirmed' }, { d: '18', avail: 'confirmed' }, { d: '19', avail: 'waitlist' },
    { d: '20', avail: 'confirmed' }, { d: '21', avail: 'rac' }, { d: '22', avail: 'confirmed' }, { d: '23', avail: 'waitlist' },
  ]},
  { cls: '2A', dates: [
    { d: '17', avail: 'confirmed' }, { d: '18', avail: 'confirmed' }, { d: '19', avail: 'confirmed' },
    { d: '20', avail: 'rac' }, { d: '21', avail: 'confirmed' }, { d: '22', avail: 'waitlist' }, { d: '23', avail: 'confirmed' },
  ]},
  { cls: '3A', dates: [
    { d: '17', avail: 'confirmed' }, { d: '18', avail: 'waitlist' }, { d: '19', avail: 'confirmed' },
    { d: '20', avail: 'confirmed' }, { d: '21', avail: 'confirmed' }, { d: '22', avail: 'confirmed' }, { d: '23', avail: 'rac' },
  ]},
]

const fareData = {
  train: '12951 · Mumbai Rajdhani',
  cls: '3A · Third AC',
  quota: 'General',
  adult: 1390,
  child: 695,
  tatkal: 1825,
  dynamic: 1580,
  serviceCharge: 35,
  gst: 70,
}

const availDotColor = (a: string) =>
  a === 'confirmed' ? '#2E7D32' : a === 'rac' ? '#F9A825' : '#D32F2F'

const statusChipStyle = (t: string) => {
  if (t === 'confirmed') return { bg: 'rgba(46,125,50,0.1)', color: '#2E7D32' }
  if (t === 'rac') return { bg: 'rgba(249,168,37,0.12)', color: '#F9A825' }
  return { bg: 'rgba(211,47,47,0.1)', color: '#D32F2F' }
}

export default function BookingsScreen({ darkMode }: Props) {
  const [activeTab, setActiveTab] = useState(0)
  const [pnrInput, setPnrInput] = useState('')
  const [showResult, setShowResult] = useState(false)
  const [selectedAvailCls, setSelectedAvailCls] = useState('2A')

  const bg = darkMode ? '#0F1115' : '#F6F7F9'
  const card = darkMode ? '#171A1F' : '#FFFFFF'
  const ink = darkMode ? '#FFFFFF' : '#111111'
  const muted = darkMode ? '#A5A5A5' : '#666666'
  const divider = darkMode ? '#1E2128' : '#E8E8E8'

  return (
    <div style={{ background: bg, minHeight: '100%' }}>
      {/* Header */}
      <div className="px-6 pt-4 pb-3">
        <h1 style={{ fontFamily: 'Poppins', fontSize: 18, fontWeight: 700, color: ink, margin: 0 }}>
          Bookings
        </h1>
      </div>

      {/* Tabs */}
      <div className="px-6 mb-4">
        <div className="flex" style={{ background: card, borderRadius: 12, padding: 4, border: `1px solid ${divider}` }}>
          {tabs.map((t, i) => (
            <button key={t} onClick={() => { setActiveTab(i); setShowResult(false) }}
              style={{
                flex: 1, height: 34, borderRadius: 9, border: 'none', cursor: 'pointer',
                fontFamily: 'Nunito', fontSize: 10, fontWeight: 700,
                background: activeTab === i ? '#0B5CAD' : 'transparent',
                color: activeTab === i ? '#fff' : muted,
                transition: 'all 0.2s',
              }}>
              {t}
            </button>
          ))}
        </div>
      </div>

      {/* PNR Status */}
      {activeTab === 0 && (
        <div className="px-6">
          <div className="mb-4">
            <div className="flex items-center gap-3 px-4 mb-3"
              style={{ height: 54, background: card, borderRadius: 14, border: `1.5px solid ${divider}` }}>
              <CreditCard size={16} color="#0B5CAD" strokeWidth={2} />
              <input
                placeholder="Enter 10-digit PNR number"
                value={pnrInput}
                onChange={e => setPnrInput(e.target.value.replace(/\D/g, '').slice(0, 10))}
                style={{
                  flex: 1, border: 'none', outline: 'none', background: 'transparent',
                  fontFamily: 'Poppins', fontSize: 14, fontWeight: 600, color: ink,
                  letterSpacing: '0.08em',
                }}
              />
              {pnrInput.length > 0 && (
                <span style={{ fontFamily: 'Nunito', fontSize: 10, color: muted }}>{pnrInput.length}/10</span>
              )}
            </div>
            <button
              onClick={() => setShowResult(true)}
              style={{
                width: '100%', height: 48, background: '#0B5CAD', borderRadius: 13, border: 'none',
                cursor: 'pointer', fontFamily: 'Poppins', fontSize: 14, fontWeight: 700, color: '#fff',
              }}>
              Check Status
            </button>
          </div>

          {showResult && (
            <div className="slide-up" style={{ background: card, borderRadius: 18, border: `1px solid ${divider}`, overflow: 'hidden' }}>
              {/* Train info */}
              <div className="p-4" style={{ borderBottom: `1px solid ${divider}`, background: 'rgba(11,92,173,0.04)' }}>
                <div className="flex items-center justify-between mb-1">
                  <span style={{ fontFamily: 'Nunito', fontSize: 9, color: '#0B5CAD', fontWeight: 700, textTransform: 'uppercase', letterSpacing: '0.06em' }}>
                    PNR · {pnrData.pnr}
                  </span>
                  {pnrData.chartPrepared && (
                    <span style={{ fontFamily: 'Nunito', fontSize: 8, fontWeight: 700, color: '#2E7D32', background: 'rgba(46,125,50,0.1)', padding: '2px 7px', borderRadius: 4 }}>
                      CHART PREPARED
                    </span>
                  )}
                </div>
                <p style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 700, color: ink, margin: '2px 0' }}>
                  {pnrData.train}
                </p>
                <p style={{ fontFamily: 'Nunito', fontSize: 10, color: muted, margin: 0 }}>{pnrData.date}</p>
                <div className="flex items-center gap-2 mt-2">
                  <span style={{ fontFamily: 'Nunito', fontSize: 10, color: muted }}>{pnrData.depart}</span>
                  <ChevronRight size={10} color={muted} />
                  <span style={{ fontFamily: 'Nunito', fontSize: 10, color: muted }}>{pnrData.arrive}</span>
                </div>
              </div>

              {/* Passengers */}
              <div className="p-4">
                <p style={{ fontFamily: 'Poppins', fontSize: 9, fontWeight: 700, color: muted, marginBottom: 10, textTransform: 'uppercase', letterSpacing: '0.06em' }}>
                  Passengers
                </p>
                <div className="flex flex-col gap-3">
                  {pnrData.passengers.map((p, i) => {
                    const chipStyle = statusChipStyle(p.statusType)
                    return (
                      <div key={i} className="flex items-center justify-between">
                        <div className="flex items-center gap-3">
                          <div className="flex items-center justify-center rounded-full text-white text-xs font-bold"
                            style={{ width: 32, height: 32, background: '#0B5CAD', fontFamily: 'Poppins', fontSize: 11 }}>
                            {p.name.split(' ').map(n => n[0]).join('')}
                          </div>
                          <div>
                            <p style={{ fontFamily: 'Nunito', fontSize: 12, fontWeight: 700, color: ink, margin: 0 }}>
                              {p.name}
                            </p>
                            <p style={{ fontFamily: 'Nunito', fontSize: 9, color: muted, margin: 0 }}>
                              Age {p.age} · {p.coach} · {p.berth}
                            </p>
                          </div>
                        </div>
                        <span style={{
                          fontFamily: 'Nunito', fontSize: 10, fontWeight: 800,
                          padding: '4px 10px', borderRadius: 6,
                          background: chipStyle.bg, color: chipStyle.color,
                        }}>
                          {p.status}
                        </span>
                      </div>
                    )
                  })}
                </div>
              </div>
            </div>
          )}
        </div>
      )}

      {/* Seat Availability */}
      {activeTab === 1 && (
        <div className="px-6">
          <div className="flex gap-2 mb-4 overflow-x-auto no-scrollbar pb-1">
            {['1A', '2A', '3A', 'SL', 'CC', '2S'].map(c => (
              <button key={c}
                onClick={() => setSelectedAvailCls(c)}
                style={{
                  padding: '6px 16px', borderRadius: 8, cursor: 'pointer',
                  background: selectedAvailCls === c ? '#0B5CAD' : card,
                  color: selectedAvailCls === c ? '#fff' : muted,
                  fontFamily: 'Nunito', fontSize: 11, fontWeight: 700,
                  border: `1px solid ${selectedAvailCls === c ? '#0B5CAD' : divider}`,
                  flexShrink: 0,
                  transition: 'all 0.15s',
                }}>
                {c}
              </button>
            ))}
          </div>

          {availData.map(row => (
            <div key={row.cls} className="mb-3 p-4"
              style={{ background: card, borderRadius: 16, border: `1px solid ${divider}` }}>
              <p style={{ fontFamily: 'Poppins', fontSize: 12, fontWeight: 700, color: ink, marginBottom: 10 }}>
                {row.cls}
              </p>
              <div className="flex gap-2">
                {row.dates.map(d => (
                  <div key={d.d} className="flex-1 flex flex-col items-center gap-1.5">
                    <div style={{
                      width: 28, height: 28, borderRadius: 8,
                      background: availDotColor(d.avail) + '18',
                      border: `2px solid ${availDotColor(d.avail)}`,
                      display: 'flex', alignItems: 'center', justifyContent: 'center',
                    }}>
                      <span style={{ fontFamily: 'Nunito', fontSize: 9, fontWeight: 800, color: availDotColor(d.avail) }}>
                        {d.d}
                      </span>
                    </div>
                    <div style={{ width: 6, height: 6, borderRadius: '50%', background: availDotColor(d.avail) }} />
                  </div>
                ))}
              </div>
              <div className="flex items-center gap-4 mt-3">
                {[['#2E7D32', 'Available'], ['#F9A825', 'RAC'], ['#D32F2F', 'Waitlist']].map(([c, l]) => (
                  <div key={l} className="flex items-center gap-1">
                    <div style={{ width: 6, height: 6, borderRadius: '50%', background: c }} />
                    <span style={{ fontFamily: 'Nunito', fontSize: 8, color: muted, fontWeight: 600 }}>{l}</span>
                  </div>
                ))}
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Fare Lookup */}
      {activeTab === 2 && (
        <div className="px-6 pb-4">
          <div className="p-4 mb-3"
            style={{ background: card, borderRadius: 16, border: `1px solid ${divider}` }}>
            <p style={{ fontFamily: 'Poppins', fontSize: 13, fontWeight: 700, color: ink, marginBottom: 2 }}>
              {fareData.train}
            </p>
            <p style={{ fontFamily: 'Nunito', fontSize: 11, color: muted }}>
              {fareData.cls} · {fareData.quota} Quota
            </p>
          </div>

          <div style={{ background: card, borderRadius: 16, border: `1px solid ${divider}`, overflow: 'hidden' }}>
            {[
              { label: 'Adult Fare', value: `₹${fareData.adult}`, highlight: false },
              { label: 'Child Fare (5-12 yrs)', value: `₹${fareData.child}`, highlight: false },
              { label: 'Tatkal Fare', value: `₹${fareData.tatkal}`, highlight: false },
              { label: 'Dynamic Fare', value: `₹${fareData.dynamic}`, highlight: false },
              { label: 'Service Charge', value: `₹${fareData.serviceCharge}`, highlight: false },
              { label: 'GST (5%)', value: `₹${fareData.gst}`, highlight: false },
              { label: 'Total Payable', value: `₹${fareData.adult + fareData.serviceCharge + fareData.gst}`, highlight: true },
            ].map((row, i, arr) => (
              <div key={row.label} className="flex items-center justify-between px-4 py-3"
                style={{
                  borderBottom: i < arr.length - 1 ? `1px solid ${divider}` : 'none',
                  background: row.highlight ? 'rgba(11,92,173,0.06)' : 'transparent',
                }}>
                <span style={{ fontFamily: 'Nunito', fontSize: 12, fontWeight: row.highlight ? 700 : 500, color: row.highlight ? ink : muted }}>
                  {row.label}
                </span>
                <span style={{ fontFamily: 'Poppins', fontSize: row.highlight ? 15 : 13, fontWeight: 700, color: row.highlight ? '#0B5CAD' : ink }}>
                  {row.value}
                </span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  )
}

import type { ReactNode } from 'react'

interface Props {
  children: ReactNode
  darkMode: boolean
}

export default function PhoneFrame({ children, darkMode }: Props) {
  return (
    <div className="relative" style={{ width: 390, height: 780 }}>
      {/* Outer shell */}
      <div className="absolute inset-0 rounded-[44px] overflow-hidden"
        style={{
          boxShadow: '0 40px 80px rgba(0,0,0,0.28), 0 0 0 1.5px rgba(0,0,0,0.12)',
          background: darkMode ? '#0F1115' : '#F6F7F9',
        }}>
        {/* Notch */}
        <div className="absolute top-0 left-1/2 -translate-x-1/2 z-20"
          style={{
            width: 120,
            height: 28,
            background: darkMode ? '#000' : '#000',
            borderRadius: '0 0 20px 20px',
          }} />
        {/* Screen content */}
        <div className="absolute inset-0 top-0" style={{ paddingTop: 28 }}>
          {children}
        </div>
      </div>

      {/* Side buttons */}
      <div className="absolute left-[-4px] rounded-l-sm"
        style={{ top: 140, width: 4, height: 40, background: darkMode ? '#222' : '#bbb' }} />
      <div className="absolute left-[-4px] rounded-l-sm"
        style={{ top: 195, width: 4, height: 60, background: darkMode ? '#222' : '#bbb' }} />
      <div className="absolute left-[-4px] rounded-l-sm"
        style={{ top: 265, width: 4, height: 60, background: darkMode ? '#222' : '#bbb' }} />
      <div className="absolute right-[-4px] rounded-r-sm"
        style={{ top: 185, width: 4, height: 80, background: darkMode ? '#222' : '#bbb' }} />
    </div>
  )
}

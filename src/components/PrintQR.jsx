import { QRCodeSVG } from 'qrcode.react'
import { Printer } from 'lucide-react'
import { Button } from '@/components/ui/button'

export const QR = ({ value, size = 88 }) => <QRCodeSVG value={value} size={size} level="M" />
export function PrintButton({ label = 'In' }) {
  return <Button variant="outline" size="sm" className="no-print" onClick={() => window.print()}><Printer className="h-3.5 w-3.5" />{label}</Button>
}

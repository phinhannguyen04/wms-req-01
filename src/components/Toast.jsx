import { createContext, useCallback, useContext, useState } from 'react'
import { AlertTriangle, CheckCircle2, XCircle, X } from 'lucide-react'
import { cn } from '@/lib/utils'

const ToastCtx = createContext(null)
export const useToast = () => useContext(ToastCtx)

export function ToastProvider({ children }) {
  const [items, setItems] = useState([])
  const toast = useCallback((t) => {
    const id = Math.random().toString(36).slice(2)
    setItems((x) => [...x, { id, variant: 'success', ...(typeof t === 'string' ? { title: t } : t) }])
    setTimeout(() => setItems((x) => x.filter((i) => i.id !== id)), t.variant === 'error' ? 7000 : 4000)
  }, [])
  /** Hiển thị kết quả {ok,error} của action */
  const report = useCallback((res, okMsg) => {
    if (res.ok) toast({ title: okMsg || 'Thành công', variant: 'success' })
    else toast({ title: 'Không thực hiện được', description: res.error, variant: 'error' })
    return res.ok
  }, [toast])
  return (
    <ToastCtx.Provider value={{ toast, report }}>
      {children}
      <div className="no-print fixed bottom-4 right-4 z-[100] flex w-96 flex-col gap-2">
        {items.map((t) => (
          <div key={t.id} className={cn('flex items-start gap-2 rounded-lg border bg-card p-3 text-sm shadow-lg animate-in slide-in-from-right',
            t.variant === 'error' && 'border-red-300 bg-red-50', t.variant === 'warning' && 'border-amber-300 bg-amber-50')}>
            {t.variant === 'error' ? <XCircle className="mt-0.5 h-4 w-4 shrink-0 text-red-600" /> : t.variant === 'warning' ? <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0 text-amber-600" /> : <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-emerald-600" />}
            <div className="min-w-0 flex-1"><div className="font-medium">{t.title}</div>{t.description && <div className="break-words text-xs text-muted-foreground">{t.description}</div>}</div>
            <button onClick={() => setItems((x) => x.filter((i) => i.id !== t.id))}><X className="h-3.5 w-3.5 opacity-60" /></button>
          </div>
        ))}
      </div>
    </ToastCtx.Provider>
  )
}

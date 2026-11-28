import * as React from 'react'
import * as DialogPrimitive from '@radix-ui/react-dialog'
import { X } from 'lucide-react'
import { cn } from '@/lib/utils'

export const Dialog = DialogPrimitive.Root
export const DialogTrigger = DialogPrimitive.Trigger
export const DialogClose = DialogPrimitive.Close
const Overlay = React.forwardRef(({ className, ...p }, ref) => (
  <DialogPrimitive.Overlay ref={ref} className={cn('no-print fixed inset-0 z-50 bg-black/40 data-[state=open]:animate-in data-[state=closed]:animate-out data-[state=closed]:fade-out-0 data-[state=open]:fade-in-0', className)} {...p} />
))
Overlay.displayName = 'Overlay'

export const DialogContent = React.forwardRef(({ className, children, ...p }, ref) => (
  <DialogPrimitive.Portal>
    <Overlay />
    <DialogPrimitive.Content ref={ref} aria-describedby={undefined}
      className={cn('fixed left-1/2 top-1/2 z-50 grid w-full max-w-lg -translate-x-1/2 -translate-y-1/2 gap-3 rounded-lg border bg-card p-5 shadow-lg max-h-[90vh] overflow-auto data-[state=open]:animate-in data-[state=closed]:animate-out data-[state=closed]:fade-out-0 data-[state=open]:fade-in-0 data-[state=open]:zoom-in-95', className)} {...p}>
      {children}
      <DialogPrimitive.Close className="absolute right-3 top-3 rounded-sm opacity-70 hover:opacity-100"><X className="h-4 w-4" /></DialogPrimitive.Close>
    </DialogPrimitive.Content>
  </DialogPrimitive.Portal>
))
DialogContent.displayName = 'DialogContent'
export const DialogHeader = ({ className, ...p }) => <div className={cn('flex flex-col space-y-1', className)} {...p} />
export const DialogFooter = ({ className, ...p }) => <div className={cn('flex justify-end gap-2', className)} {...p} />
export const DialogTitle = React.forwardRef(({ className, ...p }, ref) => <DialogPrimitive.Title ref={ref} className={cn('text-base font-semibold', className)} {...p} />)
DialogTitle.displayName = 'DialogTitle'
export const DialogDescription = React.forwardRef(({ className, ...p }, ref) => <DialogPrimitive.Description ref={ref} className={cn('text-xs text-muted-foreground', className)} {...p} />)
DialogDescription.displayName = 'DialogDescription'

/** Sheet (SlideOver): Dialog trượt từ phải */
export const SheetContent = React.forwardRef(({ className, children, ...p }, ref) => (
  <DialogPrimitive.Portal>
    <Overlay />
    <DialogPrimitive.Content ref={ref} aria-describedby={undefined}
      className={cn('print-area fixed inset-y-0 right-0 z-50 flex h-full w-full max-w-3xl flex-col gap-3 overflow-auto border-l bg-card p-5 shadow-xl duration-200 data-[state=open]:animate-in data-[state=closed]:animate-out data-[state=closed]:slide-out-to-right data-[state=open]:slide-in-from-right', className)} {...p}>
      {children}
      <DialogPrimitive.Close className="no-print absolute right-4 top-4 rounded-sm opacity-70 hover:opacity-100"><X className="h-4 w-4" /></DialogPrimitive.Close>
    </DialogPrimitive.Content>
  </DialogPrimitive.Portal>
))
SheetContent.displayName = 'SheetContent'

import { Dialog, DialogDescription, DialogTitle, SheetContent } from '@/components/ui/dialog'

export default function SlideOver({ open, onOpenChange, title, description, children, width }) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <SheetContent className={width}>
        <div className="pr-6">
          <DialogTitle className="text-lg">{title}</DialogTitle>
          {description && <DialogDescription className="mt-1">{description}</DialogDescription>}
        </div>
        {children}
      </SheetContent>
    </Dialog>
  )
}

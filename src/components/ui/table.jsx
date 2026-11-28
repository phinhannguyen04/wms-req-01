import * as React from 'react'
import { cn } from '@/lib/utils'
export const Table = React.forwardRef(({ className, ...p }, ref) => (
  <div className="relative w-full overflow-auto"><table ref={ref} className={cn('w-full caption-bottom text-sm', className)} {...p} /></div>
))
Table.displayName = 'Table'
export const TableHeader = ({ className, ...p }) => <thead className={cn('[&_tr]:border-b bg-muted/50', className)} {...p} />
export const TableBody = ({ className, ...p }) => <tbody className={cn('[&_tr:last-child]:border-0', className)} {...p} />
export const TableRow = ({ className, ...p }) => <tr className={cn('border-b transition-colors hover:bg-muted/40 data-[state=selected]:bg-muted', className)} {...p} />
export const TableHead = ({ className, ...p }) => <th className={cn('h-9 px-3 text-left align-middle text-xs font-semibold text-muted-foreground whitespace-nowrap', className)} {...p} />
export const TableCell = ({ className, ...p }) => <td className={cn('px-3 py-2 align-middle', className)} {...p} />

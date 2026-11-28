import { useMemo, useState } from 'react'
import { ArrowDown, ArrowUp, ChevronLeft, ChevronRight, Search } from 'lucide-react'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { Input } from '@/components/ui/input'
import { Button } from '@/components/ui/button'
import { Checkbox } from '@/components/ui/checkbox'
import { cn, fmtQty } from '@/lib/utils'

/**
 * columns: [{key, header, render?(row), num?, mono?, sortValue?(row), className?}]
 * selectable: bật cột checkbox; selected: Set<rowKey>; onSelectedChange(Set); rowSelectable?(row)
 */
export default function DataTable({ columns, rows, rowKey, pageSize = 10, onRowClick, toolbar, searchable = true, selectable, selected, onSelectedChange, rowSelectable, rowClass, empty = 'Không có dữ liệu', initialSort }) {
  const [q, setQ] = useState('')
  const [sort, setSort] = useState(initialSort || null)
  const [page, setPage] = useState(0)

  const filtered = useMemo(() => {
    const s = q.trim().toLowerCase()
    let r = s ? rows.filter((row) => columns.some((c) => String(c.sortValue ? c.sortValue(row) : row[c.key] ?? '').toLowerCase().includes(s)) || Object.values(row).some((v) => typeof v === 'string' && v.toLowerCase().includes(s))) : rows
    if (sort) {
      const col = columns.find((c) => c.key === sort.key)
      const val = (row) => (col?.sortValue ? col.sortValue(row) : row[sort.key])
      r = [...r].sort((a, b) => { const x = val(a), y = val(b); const c = typeof x === 'number' && typeof y === 'number' ? x - y : String(x ?? '').localeCompare(String(y ?? '')); return sort.dir === 'asc' ? c : -c })
    }
    return r
  }, [rows, q, sort, columns])

  const pages = Math.max(1, Math.ceil(filtered.length / pageSize))
  const cur = Math.min(page, pages - 1)
  const view = filtered.slice(cur * pageSize, cur * pageSize + pageSize)
  const selectableRows = view.filter((r) => !rowSelectable || rowSelectable(r))
  const allSel = selectableRows.length > 0 && selectableRows.every((r) => selected?.has(rowKey(r)))
  const toggleAll = () => {
    const n = new Set(selected)
    selectableRows.forEach((r) => (allSel ? n.delete(rowKey(r)) : n.add(rowKey(r))))
    onSelectedChange(n)
  }
  const toggle = (r) => { const n = new Set(selected); const k = rowKey(r); n.has(k) ? n.delete(k) : n.add(k); onSelectedChange(n) }

  return (
    <div className="space-y-2">
      <div className="no-print flex flex-wrap items-center gap-2">
        {searchable && (
          <div className="relative">
            <Search className="absolute left-2 top-2.5 h-4 w-4 text-muted-foreground" />
            <Input className="h-9 w-56 pl-8" placeholder="Tìm nhanh..." value={q} onChange={(e) => { setQ(e.target.value); setPage(0) }} />
          </div>
        )}
        {toolbar}
        <span className="ml-auto text-xs text-muted-foreground">{filtered.length} dòng</span>
      </div>
      <div className="rounded-lg border bg-card">
        <Table>
          <TableHeader>
            <TableRow>
              {selectable && <TableHead className="w-8"><Checkbox checked={allSel} onCheckedChange={toggleAll} aria-label="Chọn tất cả" /></TableHead>}
              {columns.map((c) => (
                <TableHead key={c.key} className={cn(c.num && 'text-right', c.className, c.sortable !== false && 'cursor-pointer select-none')}
                  onClick={() => c.sortable !== false && setSort((s) => (s?.key === c.key ? (s.dir === 'asc' ? { key: c.key, dir: 'desc' } : null) : { key: c.key, dir: 'asc' }))}>
                  <span className="inline-flex items-center gap-1">{c.header}{sort?.key === c.key && (sort.dir === 'asc' ? <ArrowUp className="h-3 w-3" /> : <ArrowDown className="h-3 w-3" />)}</span>
                </TableHead>
              ))}
            </TableRow>
          </TableHeader>
          <TableBody>
            {view.length === 0 && <TableRow><TableCell colSpan={columns.length + (selectable ? 1 : 0)} className="py-8 text-center text-muted-foreground">{empty}</TableCell></TableRow>}
            {view.map((r) => (
              <TableRow key={rowKey(r)} className={cn(onRowClick && 'cursor-pointer', rowClass?.(r))} onClick={() => onRowClick?.(r)}>
                {selectable && (
                  <TableCell onClick={(e) => e.stopPropagation()}><Checkbox disabled={rowSelectable && !rowSelectable(r)} checked={selected?.has(rowKey(r))} onCheckedChange={() => toggle(r)} /></TableCell>
                )}
                {columns.map((c) => (
                  <TableCell key={c.key} className={cn(c.num && 'num text-right', c.mono && 'num text-xs', c.className)}>
                    {c.render ? c.render(r) : c.num ? fmtQty(r[c.key]) : (r[c.key] === '' || r[c.key] == null ? <span className="text-muted-foreground">—</span> : r[c.key])}
                  </TableCell>
                ))}
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </div>
      {pages > 1 && (
        <div className="no-print flex items-center justify-end gap-2 text-xs">
          <Button variant="outline" size="icon" disabled={cur === 0} onClick={() => setPage(cur - 1)}><ChevronLeft className="h-4 w-4" /></Button>
          <span>Trang {cur + 1}/{pages}</span>
          <Button variant="outline" size="icon" disabled={cur >= pages - 1} onClick={() => setPage(cur + 1)}><ChevronRight className="h-4 w-4" /></Button>
        </div>
      )}
    </div>
  )
}
